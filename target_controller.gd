extends Area3D
class_name TargetController

signal enemy_reached(enemy: Node3D)

const TARGET_MATERIAL := preload("res://materials/target_material.tres")
const PULSE_TIME := 0.18
const PULSE_SCALE := 1.35
const SHRINK_TIME := 0.12
const DEBRIS_AMOUNT := 26
const DEBRIS_LIFETIME := 0.8

@export var dont_stand_near_label : Label3D
@export var near_radius := 1.5
@export var near_min_alpha := 0.05
@export var near_max_alpha := 0.6

@onready var near_circle : Node3D = $"Near Circle"
@onready var near_circle_mesh : MeshInstance3D = $"Near Circle/Near Circle Mesh"
@onready var target_mesh : MeshInstance3D = $MeshInstance3D
@onready var collision_shape : CollisionShape3D = $CollisionShape3D

var _near_material : StandardMaterial3D
var _mesh_base_scale := Vector3.ONE
var _dying := false

func _ready() -> void:
	dont_stand_near_label.visible = false
	near_circle.visible = false
	_near_material = near_circle_mesh.material_override as StandardMaterial3D
	_mesh_base_scale = target_mesh.scale
	body_entered.connect(_on_body_entered)

func update_near_circle(player_position: Vector3) -> void:
	if _dying:
		return
	var distance := global_position.distance_to(player_position)
	near_circle.visible = distance <= near_radius
	if not near_circle.visible or _near_material == null:
		return
	var closeness := clampf(1.0 - distance / near_radius, 0.0, 1.0)
	var color := _near_material.albedo_color
	color.a = lerpf(near_min_alpha, near_max_alpha, closeness)
	_near_material.albedo_color = color

func _on_body_entered(body: Node3D) -> void:
	if _dying or not body is EnemyController:
		return
	_dying = true
	set_deferred("monitoring", false)
	collision_shape.set_deferred("disabled", true)
	near_circle.visible = false
	dont_stand_near_label.visible = false
	enemy_reached.emit(body)

func play_death() -> void:
	if not _dying:
		return
	var tween := create_tween()
	for i in 2:
		tween.tween_property(target_mesh, "scale", _mesh_base_scale * PULSE_SCALE, PULSE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(target_mesh, "scale", _mesh_base_scale, PULSE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	var end_scale := _mesh_base_scale * 0.05
	tween.tween_property(target_mesh, "scale", end_scale, SHRINK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(_finish_death)

func _finish_death() -> void:
	if not is_inside_tree() or not _dying:
		return
	Audio.play_target_death()
	_spawn_debris()
	target_mesh.visible = false

func _spawn_debris() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.06, 0.06, 0.06)
	box.material = TARGET_MATERIAL

	var debris := CPUParticles3D.new()
	debris.emitting = false
	debris.local_coords = false
	debris.mesh = box
	debris.amount = DEBRIS_AMOUNT
	debris.lifetime = DEBRIS_LIFETIME
	debris.one_shot = true
	debris.explosiveness = 1.0
	debris.direction = Vector3.UP
	debris.spread = 180.0
	debris.initial_velocity_min = 1.5
	debris.initial_velocity_max = 3.5
	debris.gravity = Vector3(0.0, -9.8, 0.0)
	debris.damping_min = 1.0
	debris.damping_max = 2.0
	debris.scale_amount_min = 0.7
	debris.scale_amount_max = 1.5
	debris.finished.connect(debris.queue_free)

	get_parent().add_child(debris)
	debris.global_position = global_position + Vector3(0.0, 0.15, 0.0)
	debris.emitting = true

func reset_target() -> void:
	_dying = false
	target_mesh.scale = _mesh_base_scale
	target_mesh.visible = true
	collision_shape.disabled = false
	monitoring = true
	near_circle.visible = false
	dont_stand_near_label.visible = false

func show_dont_stand_near_label():
	dont_stand_near_label.visible = true
	await get_tree().create_timer(1.0).timeout
	dont_stand_near_label.visible = false
