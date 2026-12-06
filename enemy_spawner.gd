extends Node

@export var target : Node3D
@export var spawn_delta : Vector2 = Vector2(-1.9, 1.9)
@export var top_spawn_area : Node3D
@export var left_spawn_area : Node3D
@export var spawn_count_range : Vector2i = Vector2i(1, 5)
@export var spawn_wait_delta : Vector2 = Vector2(0.5, 2.0)

@onready var enemy_prefab : PackedScene = load("res://enemy.tscn")

var _spawning := false
var _wait_time := 0.0

func start_spawning() -> void:
	_spawning = true
	_wait_time = _roll_wait()

func stop_spawning() -> void:
	_spawning = false

func clear_enemies(keep: Node = null) -> void:
	for child in get_children():
		if child is EnemyController and child != keep:
			child.queue_free()

func _process(delta: float) -> void:
	if not _spawning:
		return
	_wait_time -= delta
	if _wait_time <= 0.0:
		_wait_time = _roll_wait()
		_spawn_enemy()

func _roll_wait() -> float:
	return randf_range(spawn_wait_delta.x, spawn_wait_delta.y)

func _spawn_enemy() -> void:
	var areas : Array[Node3D] = []
	if top_spawn_area:
		areas.append(top_spawn_area)
	if left_spawn_area:
		areas.append(left_spawn_area)
	if areas.is_empty():
		return

	var spawn_area : Node3D = areas.pick_random()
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
			enemy.enemy_destroyed.connect(%RoundController._on_enemy_destroyed)
