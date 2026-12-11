extends SceneTree

var _errors: int = 0

func _init() -> void:
	print("=== CI Validation: Checking all GDScripts and Scenes ===")
	var files: Array[String] = []
	_collect_files("res://scripts", files, ".gd")
	_collect_files("res://scenes", files, ".tscn")
	files.sort()

	for path in files:
		if path == "res://scripts/tools/ci_check.gd":
			continue
		var res := ResourceLoader.load(path)
		if res == null:
			push_error("CI CHECK FAILED: Could not load " + path)
			_errors += 1
			continue
		if res is GDScript:
			var err := res.reload()
			if err != OK:
				push_error("CI CHECK FAILED: GDScript error in " + path + " (code " + str(err) + ")")
				_errors += 1
				continue
		elif res is PackedScene:
			var inst := res.instantiate()
			if inst == null:
				push_error("CI CHECK FAILED: Could not instantiate scene " + path)
				_errors += 1
				continue
			inst.free()
		print("OK: " + path)

	if _errors > 0:
		push_error("CI Validation failed with %d error(s)." % _errors)
		quit(1)
	else:
		print("=== CI Validation PASSED (%d files checked) ===" % files.size())
		quit(0)

func _collect_files(dir_path: String, out_files: Array[String], ext: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var item := dir.get_next()
	while item != "":
		if not item.begins_with("."):
			var full := dir_path.path_join(item)
			if dir.current_is_dir():
				_collect_files(full, out_files, ext)
			elif item.ends_with(ext):
				out_files.append(full)
		item = dir.get_next()
	dir.list_dir_end()
