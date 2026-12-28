extends SceneTree
## Runs every tests/test_*.gd file. Use scripts/test.sh.


func _init() -> void:
	var failed: int = 0
	var passed: int = 0
	for file: String in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + file)
		for method: Dictionary in script.get_script_method_list():
			var title: String = method["name"]
			if not title.begins_with("test_"):
				continue
			var test: TestCase = script.new()
			test.call(title)
			if test.checks == 0:
				test.failures.append("made no checks (it may have crashed)")
			if test.failures.is_empty():
				passed += 1
			else:
				failed += 1
				print("FAIL %s %s" % [file, title])
				for failure: String in test.failures:
					print("     " + failure)
	print("%d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 and passed > 0 else 1)
