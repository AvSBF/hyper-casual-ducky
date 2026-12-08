extends RigidBody3D
class_name EnemyController

signal enemy_destroyed

enum Kind { NORMAL, FAST, TELEPORT, TANK }

const ENEMY_MATERIAL := preload("res://materials/enemy.tres")
const SHRINK_TIME := 0.12
const DEBRIS_AMOUNT := 30
const DEBRIS_LIFETIME := 0.8
const TELEPORT_INTERVAL := 3.0
const TELEPORT_FRACTION := 0.45
const STUN_TIME := 0.35
const COLORS := {
	Kind.NORMAL: Color(0.81, 0.0, 0.0),
	Kind.FAST: Color(1.0, 0.83, 0.1),
	Kind.TELEPORT: Color(0.62, 0.2, 0.95),
	Kind.TANK: Color(1.0, 0.45, 0.08),
}
const SPEED_MULT := {
	Kind.NORMAL: 1.0,
	Kind.FAST: 1.8,
	Kind.TELEPORT: 0.65,
	Kind.TANK: 0.7,
}

@export var kind := Kind.NORMAL
@export var move_speed : float = 3.0

var target : Node3D = null
var target_position : Vector3 = Vector3.ZERO

var _dying := false
var _hits_left := 1
var _stun_left := 0.0
var _teleport_left := 0.0

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)
	_teleport_left = TELEPORT_INTERVAL

func configure(new_kind: int) -> void:
	kind = new_kind
	move_speed *= SPEED_MULT[kind]
	_hits_left = 2 if kind == Kind.TANK else 1
	var mesh: MeshInstance3D = $MeshInstance3D
	var material := (mesh.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
	material.albedo_color = COLORS[kind]
	mesh.material_override = material

func set_target(new_target: Node3D) -> void:
	target = new_target
	if target:
		target_position = Vector3(target.global_position.x, global_position.y, target.global_position.z)

func _physics_process(_delta: float) -> void:
	if _dying or target == null:
		return

	if _stun_left > 0.0:
		_stun_left = maxf(_stun_left - _delta, 0.0)
		linear_velocity.x = 0.0
		linear_velocity.z = 0.0
		return

	if kind == Kind.TELEPORT:
		_teleport_left -= _delta
		if _teleport_left <= 0.0:
			_teleport_left = TELEPORT_INTERVAL
			_teleport()

	var current_target := Vector3(target_position.x, global_position.y, target_position.z)
	var direction := global_position.direction_to(current_target)
	
	if global_position.distance_to(current_target) > 0.1:
		linear_velocity.x = direction.x * move_speed
		linear_velocity.z = direction.z * move_speed
	else:
		linear_velocity.x = 0.0
		linear_velocity.z = 0.0

func _teleport() -> void:
	var goal := Vector3(target_position.x, global_position.y, target_position.z)
	if global_position.distance_to(goal) < 0.4:
		return
	global_position = global_position.lerp(goal, TELEPORT_FRACTION)
	Audio.play_teleport()
	var mesh: MeshInstance3D = $MeshInstance3D
	mesh.scale = Vector3.ONE * 0.45
	var tween := create_tween()
	tween.tween_property(mesh, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_body_entered(body: Node3D) -> void:
	if _dying or _stun_left > 0.0 or not body.is_in_group("player"):
		return

	if _hits_left > 1:
		_hits_left -= 1
		_stun_left = STUN_TIME
		linear_velocity = Vector3.ZERO
		var away := global_position - body.global_position
		away.y = 0.0
		if away.length() > 0.01:
			set_deferred("global_position", global_position + away.normalized() * 0.4)
		Audio.play_heavy()
		_punch()
		return

	_die()

func _punch() -> void:
	var mesh: MeshInstance3D = $MeshInstance3D
	var tween := create_tween()
	tween.tween_property(mesh, "scale", Vector3.ONE * 1.3, 0.07)
	tween.tween_property(mesh, "scale", Vector3.ONE, 0.1)

func _die() -> void:
	_dying = true
	target = null
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	set_deferred("freeze", true)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	$CollisionShape3D.set_deferred("disabled", true)
	Audio.play_hit()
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
	Audio.play_shatter()
	_spawn_debris()
	queue_free()

func _spawn_debris() -> void:
	var mesh_material := $MeshInstance3D.material_override as StandardMaterial3D
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.1, 0.1)
	box.material = mesh_material if mesh_material else ENEMY_MATERIAL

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
