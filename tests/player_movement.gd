extends Node3D

var p: CharacterBody3D
var failed := false

func check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		failed = true

func steps(n: int) -> void:
	for i in n:
		p._physics_process(1.0 / 60.0)

func _ready() -> void:
	var scene: Node = load("res://game_scene.tscn").instantiate()
	add_child(scene)
	p = scene.get_node("Player")
	p.button_press_delay = 0.0
	var start_rot := p.global_rotation

	check("start_position", p.global_position.is_equal_approx(Vector3(0, 0.25, 0)))

	p._move(Vector3.FORWARD)
	steps(600)
	check("up stops at limit", p.global_position.is_equal_approx(Vector3(0, 0.25, -1.9)))
	check("y static", is_equal_approx(p.global_position.y, 0.25))
	check("rotation static", p.global_rotation.is_equal_approx(start_rot))

	p._move(Vector3.LEFT)
	steps(600)
	check("left from up limit", p.global_position.is_equal_approx(Vector3(-1.9, 0.25, -1.9)))

	p.global_position = Vector3(0, 0.25, 0)
	p._target = p.global_position
	p._move(Vector3.FORWARD)
	steps(10)
	var z_at_turn := p.global_position.z
	p._move(Vector3.LEFT)
	steps(600)
	check("interrupt keeps other axis", p.global_position.is_equal_approx(Vector3(-1.9, 0.25, z_at_turn)))
	check("interrupt actually moved up", z_at_turn < -0.1)

	p.global_position = Vector3(0, 0.25, 0)
	p._target = p.global_position
	p._swipe(Vector2(0, -120))
	steps(600)
	check("swipe up", p.global_position.is_equal_approx(Vector3(0, 0.25, -1.9)))

	p.global_position = Vector3(0, 0.25, 0)
	p._target = p.global_position
	p._swipe(Vector2(10, 10))
	steps(100)
	check("small swipe ignored", p.global_position.is_equal_approx(Vector3(0, 0.25, 0)))

	var key := InputEventKey.new()
	key.physical_keycode = KEY_D
	key.pressed = true
	p._unhandled_input(key)
	steps(600)
	check("WASD D", p.global_position.is_equal_approx(Vector3(1.9, 0.25, 0)))

	key = InputEventKey.new()
	key.physical_keycode = KEY_UP
	key.pressed = true
	p._unhandled_input(key)
	steps(600)
	check("arrow up from right edge", p.global_position.is_equal_approx(Vector3(1.9, 0.25, -1.9)))

	var before := p.global_position
	p._physics_process(1.0)
	check("no drift past limit", p.global_position.is_equal_approx(before))

	p.button_press_delay = 0.3
	p.reset()
	p._move(Vector3.FORWARD)
	steps(1)
	p._move(Vector3.LEFT)
	steps(600)
	check("input delay blocks rapid turn", p.global_position.is_equal_approx(Vector3(0, 0.25, -1.9)))

	print("RESULT ", "FAILED" if failed else "OK")
	get_tree().quit(1 if failed else 0)
