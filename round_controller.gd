extends Node

var time_survived: float

func _ready() -> void:
	time_survived = 0

func _physics_process(delta: float) -> void:
	time_survived += delta
	%"Game UI".get_child(0).set_time(time_survived)
