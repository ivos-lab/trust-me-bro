extends SceneTree

const SKIP_PATHS := {
	"res://.godot": true,
	"res://addons": true,
	"res://debug": true,
	"res://reports": true,
}
const EXTENSIONS := {"gd": true, "tscn": true, "tres": true}


func _initialize() -> void:
	var resources_checked := 0
	var resources_failed := 0
	var queue: Array[String] = ["res://"]

	while not queue.is_empty():
		var dir_path: String = queue.pop_back()
		var dir := DirAccess.open(dir_path)
		if dir == null:
			push_error("FAIL open dir: %s" % dir_path)
			resources_failed += 1
			continue
		for dir_name: String in dir.get_directories():
			var child_path := dir_path.path_join(dir_name)
			if not SKIP_PATHS.has(child_path):
				queue.append(child_path)
		for file_name: String in dir.get_files():
			if not EXTENSIONS.has(file_name.get_extension()):
				continue
			var res_path := dir_path.path_join(file_name)
			resources_checked += 1
			var res := ResourceLoader.load(res_path)
			var is_broken_script: bool = (
				res is GDScript and not res.is_abstract() and not res.can_instantiate()
			)
			if res == null or is_broken_script:
				push_error("FAIL load: %s" % res_path)
				resources_failed += 1

	print("Resource load check: %d checked, %d failed" % [resources_checked, resources_failed])
	quit(1 if resources_failed > 0 or resources_checked == 0 else 0)
