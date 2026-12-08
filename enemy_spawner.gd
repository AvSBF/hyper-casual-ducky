extends Node

const DIFFICULTY_TIME := 90.0
const MAX_ALIVE_BASE := 8
const MAX_ALIVE_BONUS := 8
const SPEED_BONUS := 1.8
const EXTRA_COUNT := 2
const WAIT_FACTOR := 0.6
const FAST_UNLOCK := 12.0
const TELEPORT_UNLOCK := 25.0
const TANK_UNLOCK := 40.0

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
	var scale := lerpf(1.0, WAIT_FACTOR, _difficulty())
	return randf_range(spawn_wait_delta.x, spawn_wait_delta.y) * scale

func _difficulty() -> float:
	var time: float = %RoundController.time_survived
	return clampf(time / DIFFICULTY_TIME, 0.0, 1.0)

func _pick_kind() -> int:
	var time: float = %RoundController.time_survived
	var kinds := [
		EnemyController.Kind.NORMAL,
		EnemyController.Kind.NORMAL,
		EnemyController.Kind.NORMAL,
	]
	if time >= FAST_UNLOCK:
		kinds.append(EnemyController.Kind.FAST)
		kinds.append(EnemyController.Kind.FAST)
	if time >= TELEPORT_UNLOCK:
		kinds.append(EnemyController.Kind.TELEPORT)
		kinds.append(EnemyController.Kind.TELEPORT)
	if time >= TANK_UNLOCK:
		kinds.append(EnemyController.Kind.TANK)
	return kinds.pick_random()

func _spawn_enemy() -> void:
	var areas : Array[Node3D] = []
	if top_spawn_area:
		areas.append(top_spawn_area)
	if left_spawn_area:
		areas.append(left_spawn_area)
	if areas.is_empty():
		return

	var difficulty := _difficulty()
	var alive := 0
	for child in get_children():
		if child is EnemyController:
			alive += 1
	var max_alive := MAX_ALIVE_BASE + int(round(difficulty * MAX_ALIVE_BONUS))
	var count := randi_range(spawn_count_range.x, spawn_count_range.y + int(round(difficulty * EXTRA_COUNT)))
	count = mini(count, max_alive - alive)
	if count <= 0:
		return

	var spawn_area : Node3D = areas.pick_random()
	for i in count:
		_create_enemy(spawn_area, difficulty, _pick_kind())

func spawn_tutorial_enemy() -> void:
	if top_spawn_area == null:
		return
	var enemy := _create_enemy(top_spawn_area, 0.0, EnemyController.Kind.NORMAL, 0.5)
	enemy.global_position = top_spawn_area.global_position + Vector3(0.0, 0.0, 0.6)

func _create_enemy(spawn_area: Node3D, difficulty: float, kind: int, speed_scale := 1.0) -> EnemyController:
	var enemy := enemy_prefab.instantiate() as EnemyController
	add_child(enemy)

	var offset := Vector3.ZERO
	if spawn_area == top_spawn_area:
		offset.x = randf_range(spawn_delta.x, spawn_delta.y)
	elif spawn_area == left_spawn_area:
		offset.z = randf_range(spawn_delta.x, spawn_delta.y)

	enemy.global_position = spawn_area.global_position + offset
	enemy.move_speed *= lerpf(1.0, SPEED_BONUS, difficulty) * speed_scale
	enemy.configure(kind)
	enemy.set_target(target)
	enemy.enemy_destroyed.connect(%RoundController._on_enemy_destroyed)
	return enemy
