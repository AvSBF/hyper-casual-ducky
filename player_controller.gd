extends CharacterBody3D

@export var offset_limit := 1.9
@export var start_position := Vector3(0, 0.25, 0)
@export var move_speed := 4.0
@export var swipe_min_distance := 32.0

var _target := Vector3.ZERO
var _touch_index := -1
var _touch_start := Vector2.ZERO

func _ready() -> void:
	global_position = start_position
	_target = global_position

func _physics_process(delta: float) -> void:
	global_position = global_position.move_toward(_target, move_speed * delta)

func _unhandled_input(event: InputEvent) -> void:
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
