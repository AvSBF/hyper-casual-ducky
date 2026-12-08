extends Node
class_name RoundController

enum State { MENU, PLAYING, ENDING, GAME_OVER }

var time_survived: float = 0.0
var enemies_destroyed: int = 0
var state: State = State.MENU

@onready var labels_controller : LabelsController = %"Game UI"
@onready var spawner : Node = get_parent().get_node("Enemy Spawner")
@onready var target : TargetController = get_parent().get_node("Target")
@onready var player : CharacterBody3D = get_parent().get_node("Player")
@onready var camera : Camera3D = get_parent().get_node("Game Camera")

var _runs : Array = []
var _camera_transform : Transform3D
var _camera_size : float
var _tutorial_step := 0
var _tutorial_start := Vector3.ZERO
const TUTORIAL_MOVE_DISTANCE := 0.6

func _ready() -> void:
	_runs = Records.load_runs()
	_camera_transform = camera.transform
	_camera_size = camera.size
	target.enemy_reached.connect(_on_enemy_reached)
	labels_controller.play_pressed.connect(_start_game)
	labels_controller.restart_pressed.connect(_start_game)
	labels_controller.menu_pressed.connect(_enter_menu)
	_enter_menu.call_deferred()

func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return
	if _tutorial_step > 0:
		_update_tutorial()
		return
	time_survived += delta
	labels_controller.set_time_survived(time_survived)

func _enter_menu() -> void:
	state = State.MENU
	_tutorial_step = 0
	player.disable_input = true
	spawner.stop_spawning()
	spawner.clear_enemies()
	target.reset_target()
	camera.transform = _camera_transform
	camera.size = _camera_size
	labels_controller.reset_overlays()
	labels_controller.set_hud_visible(false)
	labels_controller.show_menu(Records.best_time(_runs), _runs)

func _start_game() -> void:
	state = State.PLAYING
	time_survived = 0.0
	enemies_destroyed = 0
	_tutorial_step = 0
	player.reset()
	target.reset_target()
	camera.transform = _camera_transform
	camera.size = _camera_size
	labels_controller.reset_overlays()
	labels_controller.hide_menu()
	labels_controller.set_hud_visible(true)
	labels_controller.set_time_survived(0)
	labels_controller.set_enemies_destroyed(0)
	spawner.clear_enemies()
	if Records.tutorial_done():
		spawner.start_spawning()
	else:
		_begin_tutorial()

func _begin_tutorial() -> void:
	_tutorial_step = 1
	_tutorial_start = player.global_position
	Records.mark_tutorial_done()
	labels_controller.show_tutorial(labels_controller.move_hint_text())

func _update_tutorial() -> void:
	if _tutorial_step != 1:
		return
	if player.global_position.distance_to(_tutorial_start) < TUTORIAL_MOVE_DISTANCE:
		return
	_tutorial_step = 2
	labels_controller.show_tutorial("CATCH THE ENEMY")
	spawner.spawn_tutorial_enemy()

func _finish_tutorial() -> void:
	_tutorial_step = 0
	labels_controller.hide_tutorial()
	time_survived = 0.0
	enemies_destroyed = 0
	labels_controller.set_time_survived(0)
	labels_controller.set_enemies_destroyed(0)
	spawner.start_spawning()

func _on_enemy_destroyed() -> void:
	if state != State.PLAYING:
		return
	enemies_destroyed += 1
	labels_controller.set_enemies_destroyed(enemies_destroyed)
	labels_controller.show_praise(enemies_destroyed)
	if _tutorial_step == 2:
		_finish_tutorial()

func _on_enemy_reached(enemy: Node3D) -> void:
	if state != State.PLAYING:
		return
	var in_tutorial := _tutorial_step > 0
	_tutorial_step = 0
	labels_controller.hide_tutorial()
	state = State.ENDING
	player.disable_input = true
	spawner.stop_spawning()
	spawner.clear_enemies(enemy)
	await _zoom_camera_to(enemy).finished
	target.play_death()
	await get_tree().create_timer(1.4).timeout
	await labels_controller.fade_to_black(0.5)

	var best := maxf(Records.best_time(_runs), time_survived)
	var rank := Records.rank_for(_runs, time_survived)
	if not in_tutorial:
		_runs.append({"time": time_survived, "kills": enemies_destroyed})
		Records.save_runs(_runs)

	labels_controller.show_game_over(enemies_destroyed, time_survived, best, rank)
	state = State.GAME_OVER

func _zoom_camera_to(enemy: Node3D) -> Tween:
	var offset := Vector3(enemy.global_position.x, 0.0, enemy.global_position.z)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(camera, "global_position", camera.global_position + offset, 0.6)
	tween.tween_property(camera, "size", 3.0, 0.6)
	return tween
