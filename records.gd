extends RefCounted
class_name Records

const FILE_PATH := "user://records.json"
const TUTORIAL_PATH := "user://tutorial_done"


static func load_runs() -> Array:
	if not FileAccess.file_exists(FILE_PATH):
		return []
	var file := FileAccess.open(FILE_PATH, FileAccess.READ)
	if file == null:
		return []
	var data = JSON.parse_string(file.get_as_text())
	return data if data is Array else []


static func save_runs(runs: Array) -> void:
	var file := FileAccess.open(FILE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(runs))


static func best_time(runs: Array) -> float:
	var best := 0.0
	for run in runs:
		best = maxf(best, float(run.get("time", 0.0)))
	return best


static func sorted_runs(runs: Array) -> Array:
	var sorted := runs.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var time_a := float(a.get("time", 0.0))
		var time_b := float(b.get("time", 0.0))
		if is_equal_approx(time_a, time_b):
			return int(a.get("kills", 0)) > int(b.get("kills", 0))
		return time_a > time_b)
	return sorted


static func rank_for(runs: Array, time: float) -> int:
	var better := 0
	for run in runs:
		if float(run.get("time", 0.0)) > time:
			better += 1
	return better + 1


static func tutorial_done() -> bool:
	return FileAccess.file_exists(TUTORIAL_PATH)


static func mark_tutorial_done() -> void:
	var file := FileAccess.open(TUTORIAL_PATH, FileAccess.WRITE)
	if file:
		file.store_string("1")
