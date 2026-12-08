extends Node

const DASH_TIMEOUT := 2.0
const DASH_LENGTH := 1.45
const SPAWN_LEAD := 1.1
const KINDS := [
	EnemyController.Kind.NORMAL,
	EnemyController.Kind.FAST,
	EnemyController.Kind.NORMAL,
	EnemyController.Kind.TANK,
	EnemyController.Kind.NORMAL,
	EnemyController.Kind.TELEPORT,
	EnemyController.Kind.FAST,
	EnemyController.Kind.NORMAL,
	EnemyController.Kind.NORMAL,
	EnemyController.Kind.NORMAL,
]
const DIRS := [
	Vector3(1.0, 0.0, 0.0),
	Vector3(0.0, 0.0, 1.0),
	Vector3(-1.0, 0.0, 0.0),
	Vector3(0.0, 0.0, -1.0),
]

var scene: Node
var round: RoundController
var spawner: Node
var player: CharacterBody3D
var ui: LabelsController
var saved_runs: Array

func _ready() -> void:
	saved_runs = Records.load_runs()
	_watchdog()
	scene = load("res://game_scene.tscn").instantiate()
	add_child(scene)
	await get_tree().process_frame
	round = scene.get_node("RoundController")
	spawner = scene.get_node("Enemy Spawner")
	player = scene.get_node("Player")
	ui = scene.get_node("Game UI")

	round._start_game()
	round._tutorial_step = 0
	ui.hide_tutorial()
	spawner.stop_spawning()
	spawner.clear_enemies()
	round.time_survived = 0.0
	round.enemies_destroyed = 0
	ui.set_time_survived(0)
	ui.set_enemies_destroyed(0)
	await _wait(0.6)

	for i in KINDS.size():
		await _kill(KINDS[i], DIRS[i % DIRS.size()])

	await _wait(0.3)
	await _dash(player.global_position.x, -1.9)
	await _wait(0.2)
	_spawn(Vector3(-1.2, 0, 1.9), EnemyController.Kind.FAST, false)
	await _wait_game_over(20.0)
	var kills := round.enemies_destroyed
	var survived := round.time_survived
	await _wait(2.4)
	round._start_game()
	await _wait(2.6)
	Records.save_runs(saved_runs)
	print("DEMO kills=", kills, " time=", survived)
	get_tree().quit()

func _watchdog() -> void:
	await _wait(45.0)
	get_tree().quit()

func _kill(kind: int, dir: Vector3) -> void:
	var enemy := _spawn(player.global_position + dir * SPAWN_LEAD, kind)
	for i in 3:
		if not is_instance_valid(enemy) or enemy._dying or round.state != RoundController.State.PLAYING:
			break
		if i > 0:
			dir = _dir_to(enemy.global_position)
		await _swipe_along(enemy, dir)
		await _wait(0.7)
	await _wait(0.12)

func _swipe_along(enemy: EnemyController, dir: Vector3) -> void:
	var hits_before := enemy._hits_left
	var goal := player.global_position + dir * DASH_LENGTH
	goal.x = clampf(goal.x, -1.9, 1.9)
	goal.z = clampf(goal.z, -1.9, 1.9)
	goal.y = player.global_position.y
	player.set("_target", goal)
	var elapsed := 0.0
	while elapsed < DASH_TIMEOUT:
		if not is_instance_valid(enemy) or enemy._dying:
			break
		if enemy._hits_left != hits_before:
			_stop()
			return
		if player.global_position.distance_to(goal) < 0.08:
			return
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()

func _dir_to(point: Vector3) -> Vector3:
	var offset := point - player.global_position
	if absf(offset.x) >= absf(offset.z):
		return Vector3(signf(offset.x), 0.0, 0.0)
	return Vector3(0.0, 0.0, signf(offset.z))

func _stop() -> void:
	player.set("_target", player.global_position)

func _dash(x: float, z: float) -> void:
	var goal := Vector3(x, player.global_position.y, z)
	player.set("_target", goal)
	var elapsed := 0.0
	while elapsed < DASH_TIMEOUT:
		if player.global_position.distance_to(goal) < 0.08:
			return
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()

func _spawn(pos: Vector3, kind: int, frozen := true) -> EnemyController:
	var enemy: EnemyController = spawner.call("_create_enemy", spawner.get("top_spawn_area"), 0.0, kind, 1.0)
	enemy.global_position = pos
	enemy.set_target(round.target)
	enemy.can_sleep = false
	if frozen:
		enemy.move_speed = 0.0
	return enemy

func _wait_game_over(timeout: float) -> void:
	var elapsed := 0.0
	while round.state != RoundController.State.GAME_OVER and elapsed < timeout:
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
