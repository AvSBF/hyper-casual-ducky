extends Control
class_name LabelsController

signal play_pressed
signal restart_pressed
signal menu_pressed

const RANK_COLORS := [
	Color("ffd54a"),
	Color("d7dee3"),
	Color("d08a4e"),
	Color("f48fb1"),
	Color("ce93d8"),
	Color("9fa8da"),
	Color("81d4fa"),
	Color("80cbc4"),
	Color("c5e1a5"),
	Color("ffe082"),
]
const ROW_BG := Color(0.09, 0.13, 0.09, 0.85)
const ROW_TEXT := Color(0.95, 0.97, 0.95)
const RANK_TEXT := Color(0.08, 0.08, 0.08)
const PRAISE := ["GOOD JOB!", "NICE!", "GREAT!", "AWESOME!", "KEEP GOING!"]

var _runs : Array = []

@onready var hud : Control = $HUD
@onready var time_survived_label : Label = $"HUD/Time Survived Label"
@onready var enemies_destroyed_label : Label = $"HUD/Enemies Destroyed"

@onready var menu : Control = $Menu
@onready var menu_best_label : Label = $Menu/Center/VBox/Best
@onready var hint_label : Label = $Menu/Hint
@onready var play_button : Button = $Menu/Center/VBox/Play
@onready var leaderboard_button : Button = $Menu/Center/VBox/Buttons/Leaderboard
@onready var history_button : Button = $Menu/Center/VBox/Buttons/History

@onready var list_screen : Control = $"List Screen"
@onready var list_title : Label = $"List Screen/Margin/VBox/Title"
@onready var list_scroll : ScrollContainer = $"List Screen/Margin/VBox/Scroll"
@onready var list_container : VBoxContainer = $"List Screen/Margin/VBox/Scroll/List"
@onready var list_back_button : Button = $"List Screen/Margin/VBox/Back"

@onready var fade : ColorRect = $Fade
@onready var tutorial_label : Label = $Tutorial
@onready var praise_label : Label = $Praise

@onready var game_over : Control = $GameOver
@onready var kills_label : Label = $GameOver/Center/VBox/Kills
@onready var run_time_label : Label = $GameOver/Center/VBox/Time
@onready var run_best_label : Label = $GameOver/Center/VBox/Best
@onready var rank_label : Label = $GameOver/Center/VBox/Rank
@onready var play_again_button : Button = $GameOver/Center/VBox/Buttons/PlayAgain
@onready var menu_button : Button = $GameOver/Center/VBox/Buttons/Menu


func _ready() -> void:
	play_button.pressed.connect(func() -> void: play_pressed.emit())
	play_again_button.pressed.connect(func() -> void: restart_pressed.emit())
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())
	leaderboard_button.pressed.connect(_open_leaderboard)
	history_button.pressed.connect(_open_history)
	list_back_button.pressed.connect(_close_list)
	for button in [play_button, play_again_button, menu_button, leaderboard_button, history_button, list_back_button]:
		button.pressed.connect(Audio.play_click)
	set_time_survived(0)
	set_enemies_destroyed(0)
	game_over.visible = false
	list_screen.visible = false
	tutorial_label.visible = false
	praise_label.visible = false
	fade.modulate = Color(1, 1, 1, 0)
	_refresh_input_hint()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		hint_label.text = "WASD - move"
	elif event is InputEventScreenTouch and event.pressed:
		hint_label.text = "Swipe - move"


func _refresh_input_hint() -> void:
	var mobile := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	hint_label.text = "Swipe - move" if mobile else "WASD - move"


func set_time_survived(time: float) -> void:
	var minutes := int(time) / 60
	var seconds := int(time) % 60
	time_survived_label.text = "Time Survived: %02d:%02d" % [minutes, seconds]


func set_enemies_destroyed(count: int) -> void:
	enemies_destroyed_label.text = "Enemies Destroyed : %d" % count


func show_menu(best: float, runs: Array) -> void:
	_runs = runs
	menu_best_label.text = "Best time: " + format_time(best)
	list_screen.visible = false
	menu.visible = true
	hud.visible = false


func hide_menu() -> void:
	menu.visible = false


func set_hud_visible(visible_state: bool) -> void:
	hud.visible = visible_state


func reset_overlays() -> void:
	game_over.visible = false
	praise_label.visible = false
	fade.modulate = Color(1, 1, 1, 0)
	hide_tutorial()


func show_praise(kills: int) -> void:
	praise_label.text = PRAISE[(kills - 1) % PRAISE.size()]
	praise_label.visible = true
	praise_label.scale = Vector2(0.5, 0.5)
	praise_label.rotation = deg_to_rad(-12.0)
	praise_label.modulate = Color(1, 1, 1, 0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(praise_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(praise_label, "rotation", deg_to_rad(5.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(praise_label, "modulate:a", 1.0, 0.12)
	await get_tree().create_timer(0.65).timeout
	var fade_tween := create_tween().set_parallel(true)
	fade_tween.tween_property(praise_label, "modulate:a", 0.0, 0.24)
	fade_tween.tween_property(praise_label, "scale", Vector2.ONE * 1.15, 0.24)
	await fade_tween.finished
	praise_label.visible = false


func move_hint_text() -> String:
	return hint_label.text


func show_tutorial(text: String) -> void:
	tutorial_label.text = text
	tutorial_label.visible = true


func hide_tutorial() -> void:
	tutorial_label.visible = false


func fade_to_black(duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, duration)
	await tween.finished


func show_game_over(kills: int, time: float, best: float, rank: int) -> void:
	kills_label.text = "Kills: %d" % kills
	run_time_label.text = "Time: " + format_time(time)
	run_best_label.text = "Best: " + format_time(best)
	rank_label.text = "This run is your %s best" % ordinal(rank)
	game_over.visible = true


func _open_leaderboard() -> void:
	_show_list("LEADERBOARD")
	_menu_visible(false)
	var sorted := Records.sorted_runs(_runs)
	if sorted.is_empty():
		_add_empty("No runs yet")
	for i in sorted.size():
		var rank := i + 1
		var color : Color = RANK_COLORS[rank - 1] if rank <= RANK_COLORS.size() else ROW_BG
		var text : Color = RANK_TEXT if rank <= RANK_COLORS.size() else ROW_TEXT
		_add_row("%d." % rank, sorted[i], color, text)


func _open_history() -> void:
	_show_list("HISTORY")
	_menu_visible(false)
	if _runs.is_empty():
		_add_empty("No runs yet")
	for i in range(_runs.size() - 1, -1, -1):
		_add_row("#%d" % (i + 1), _runs[i], ROW_BG, ROW_TEXT)


func _show_list(title: String) -> void:
	_clear_list()
	list_title.text = title
	list_screen.visible = true
	list_scroll.scroll_vertical = 0


func _menu_visible(visible_state: bool) -> void:
	menu.visible = visible_state


func _close_list() -> void:
	list_screen.visible = false
	menu.visible = true


func _clear_list() -> void:
	for child in list_container.get_children():
		list_container.remove_child(child)
		child.queue_free()


func _add_empty(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", ROW_TEXT)
	list_container.add_child(label)


func _add_row(place_text: String, run: Dictionary, bg: Color, text_color: Color) -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 44)
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)

	var place := Label.new()
	place.text = place_text
	place.custom_minimum_size = Vector2(64, 0)
	place.add_theme_font_size_override("font_size", 20)
	place.add_theme_color_override("font_color", text_color)
	row.add_child(place)

	var time := Label.new()
	time.text = format_time(float(run.get("time", 0.0)))
	time.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time.add_theme_font_size_override("font_size", 20)
	time.add_theme_color_override("font_color", text_color)
	row.add_child(time)

	var kills := Label.new()
	kills.text = "%d kills" % int(run.get("kills", 0))
	kills.custom_minimum_size = Vector2(110, 0)
	kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kills.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kills.add_theme_font_size_override("font_size", 20)
	kills.add_theme_color_override("font_color", text_color)
	row.add_child(kills)

	list_container.add_child(panel)


static func format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%02d:%02d" % [total / 60, total % 60]


static func ordinal(number: int) -> String:
	var suffix := "th"
	var rest := number % 100
	if rest < 11 or rest > 13:
		match number % 10:
			1:
				suffix = "st"
			2:
				suffix = "nd"
			3:
				suffix = "rd"
	return str(number) + suffix
