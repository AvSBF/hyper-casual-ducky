extends CharacterBody3D

@export var offset_limit := 1.9
@export var start_position := Vector3(0, 0.25, 0)
@export var move_speed := 4.0
@export var swipe_min_distance := 32.0
@export var knockback_distance := 2.5
@export var button_press_delay := 0.3

var disable_input : bool = false
var close_to_target_timer : float = 0.0

@onready var target_zone : TargetController = %Target

var _target := Vector3.ZERO
var _touch_index := -1
var _touch_start := Vector2.ZERO

var _input_delay_left := 0.0

func _ready() -> void:
	reset()

func reset() -> void:
	global_position = start_position
	_target = start_position
	close_to_target_timer = 0.0
	disable_input = false
	_input_delay_left = 0.0

func _physics_process(delta: float) -> void:
	_input_delay_left = maxf(_input_delay_left - delta, 0.0)
	global_position = global_position.move_toward(_target, move_speed * delta)
	_check_distance(delta)

func _unhandled_input(event: InputEvent) -> void:
	if disable_input:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_UP, KEY_W:
				_move(Vector3.FORWARD)
			KEY_DOWN, KEY_S:
				_move(Vector3.BACK)
			KEY_LEFT, KEY_A:
				_move(Vector3.LEFT)
			KEY_RIGHT, KEY_D:
				_move(Vector3.RIGHT)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touch_index = event.index
			_touch_start = event.position
		elif event.index == _touch_index:
			_touch_index = -1
			_swipe(event.position - _touch_start)

func _move(direction: Vector3) -> void:
	if _input_delay_left > 0.0:
		return
	_input_delay_left = button_press_delay
	_target = global_position
	if direction.x != 0.0:
		_target.x = direction.x * offset_limit
	else:
		_target.z = direction.z * offset_limit

func _swipe(delta: Vector2) -> void:
	if delta.length() < swipe_min_distance:
		return
	if absf(delta.x) > absf(delta.y):
		_move(Vector3.RIGHT if delta.x > 0.0 else Vector3.LEFT)
	else:
		_move(Vector3.FORWARD if delta.y < 0.0 else Vector3.BACK)

func _check_distance(delta: float) -> void:
	var target_distance := global_position.distance_to(target_zone.global_position)
	target_zone.update_near_circle(global_position)
	if disable_input:
		return
		
	if target_distance < target_zone.near_radius:
		close_to_target_timer += delta
	else:
		close_to_target_timer = 0.0
		
	if close_to_target_timer > 3.0:
		var push_origin := Vector3(2.0, 0.0, 2.0)
		var shoot_dir : Vector3 = push_origin.direction_to(global_position)
		shoot_dir.y = 0.0
		shoot_dir = shoot_dir.normalized()
		
		_target = global_position + shoot_dir * knockback_distance
		
		close_to_target_timer = 0.0
		disable_input = true
		target_zone.show_dont_stand_near_label()
		_return_input()


func _return_input() -> void:
	await get_tree().create_timer(1.0).timeout
	disable_input = false
