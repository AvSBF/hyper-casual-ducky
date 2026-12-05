extends Node

@export var target : Node3D
@export var spawn_delta : Vector2 = Vector2(-1.9, 1.9)
@export var top_spawn_area : Node3D
@export var left_spawn_area : Node3D
@export var spawn_count_range : Vector2i = Vector2i(1, 5)
@export var spawn_wait_delta : Vector2 = Vector2(0.5, 2.0)

@onready var enemy_prefab : PackedScene = load("res://enemy.tscn")

func _ready() -> void:
	_start_spawn_loop()

func _start_spawn_loop() -> void:
	while true:
		var wait_time := randf_range(spawn_wait_delta.x, spawn_wait_delta.y)
		await get_tree().create_timer(wait_time).timeout
		_spawn_enemy()

func _spawn_enemy() -> void:
	var areas : Array[Node3D] = [top_spawn_area, left_spawn_area]
	var spawn_area : Node3D = areas.pick_random()
	if not spawn_area:
		return
		
	var count := randi_range(spawn_count_range.x, spawn_count_range.y)
	for i in count:
		var enemy := enemy_prefab.instantiate()
		add_child(enemy)
		
		var offset := Vector3.ZERO
		if spawn_area == top_spawn_area:
			offset.x = randf_range(spawn_delta.x, spawn_delta.y)
		elif spawn_area == left_spawn_area:
			offset.z = randf_range(spawn_delta.x, spawn_delta.y)
			
		enemy.global_position = spawn_area.global_position + offset
		
		if enemy is EnemyController:
			enemy.set_target(target)
