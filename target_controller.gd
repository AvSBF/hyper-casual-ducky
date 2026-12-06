extends Area3D
class_name TargetController

signal enemy_reached(enemy: Node3D)

@export var dont_stand_near_label : Label3D

func _ready() -> void:
	dont_stand_near_label.visible = false
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body is EnemyController:
		print("Враг вошел в зону Target!")
		enemy_reached.emit(body)

func show_dont_stand_near_label():
	dont_stand_near_label.visible = true
	await get_tree().create_timer(1.0).timeout
	dont_stand_near_label.visible = false
