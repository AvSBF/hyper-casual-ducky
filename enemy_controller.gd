extends RigidBody3D
class_name EnemyController

signal enemy_destroyed

const ENEMY_MATERIAL := preload("res://materials/enemy.tres")
const SHRINK_TIME := 0.12
const DEBRIS_AMOUNT := 30
const DEBRIS_LIFETIME := 0.8

@export var move_speed : float = 3.0

var target : Node3D = null
var target_position : Vector3 = Vector3.ZERO

var _dying := false

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

func set_target(new_target: Node3D) -> void:
	target = new_target
	if target:
		target_position = Vector3(target.global_position.x, global_position.y, target.global_position.z)

func _physics_process(_delta: float) -> void:
	if _dying or target == null:
		return
	
	var current_target := Vector3(target_position.x, global_position.y, target_position.z)
	var direction := global_position.direction_to(current_target)
	
	if global_position.distance_to(current_target) > 0.1:
		linear_velocity.x = direction.x * move_speed
		linear_velocity.z = direction.z * move_speed
	else:
		linear_velocity.x = 0.0
		linear_velocity.z = 0.0

func _on_body_entered(body: Node) -> void:
	if _dying or not body.is_in_group("player"):
		return
	_dying = true
	target = null
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	set_deferred("freeze", true)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	$CollisionShape3D.set_deferred("disabled", true)
	enemy_destroyed.emit()
	_play_death()

func _play_death() -> void:
	var mesh: MeshInstance3D = $MeshInstance3D
	var tween := create_tween()
	tween.tween_property(mesh, "scale", Vector3.ONE * 0.05, SHRINK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(_finish_death)

func _finish_death() -> void:
	if not is_inside_tree():
		return
	_spawn_debris()
	queue_free()

func _spawn_debris() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.1, 0.1)
	box.material = ENEMY_MATERIAL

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
	debris.global_position = global_position + Vector3(0.0, 0.5, 0.0)
	debris.emitting = true
