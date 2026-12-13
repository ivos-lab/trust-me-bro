extends SceneTree

const SKIP_DIRS := {".godot": true, "addons": true, "debug": true, "reports": true}
const EXTENSIONS := {"gd": true, "tscn": true, "tres": true}


func _initialize() -> void:
	var checked := 0
	var failed := 0
	var queue: Array[String] = ["res://"]

	while not queue.is_empty():
		var dir_path: String = queue.pop_back()
		var dir := DirAccess.open(dir_path)
		if dir == null:
			push_error("FAIL open dir: %s" % dir_path)
			failed += 1
			continue
		for name: String in dir.get_directories():
			if not SKIP_DIRS.has(name):
				queue.append(dir_path.path_join(name))
		for name: String in dir.get_files():
			if not EXTENSIONS.has(name.get_extension()):
				continue
			var res_path := dir_path.path_join(name)
			checked += 1
			var res := ResourceLoader.load(res_path)
			if res == null or (res is GDScript and not res.is_abstract() and not res.can_instantiate()):
				push_error("FAIL load: %s" % res_path)
				failed += 1

	print("Resource load check: %d checked, %d failed" % [checked, failed])
	quit(1 if failed > 0 or checked == 0 else 0)
