extends Label
class_name TimeSurviveLabel

func set_time(time_survived: float) -> void:
	var minutes := int(time_survived) / 60
	var seconds := int(time_survived) % 60
	text = "Time Survived: %02d:%02d" % [minutes, seconds]
