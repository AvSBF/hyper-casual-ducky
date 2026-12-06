extends RigidBody3D
class_name EnemyController

signal enemy_destroyed

@export var move_speed : float = 3.0

var target : Node3D = null
var target_position : Vector3 = Vector3.ZERO

func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

func set_target(new_target: Node3D) -> void:
	target = new_target
	if target:
		target_position = Vector3(target.global_position.x, global_position.y, target.global_position.z)

func _physics_process(_delta: float) -> void:
	if target == null:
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
	if body.is_in_group("player"):
		print("Враг столкнулся с игроком!")
		enemy_destroyed.emit()
		queue_free()
