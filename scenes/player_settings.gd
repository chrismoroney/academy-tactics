class_name PlayerSettings
extends RefCounted
## The player's choices, kept in one small file apart from the battle save.

var path: String = "user://settings.cfg"


func read(section: String, key: String, fallback: Variant) -> Variant:
	return _load().get_value(section, key, fallback)


## Changes one choice and keeps every other one in the file.
func write(section: String, key: String, value: Variant) -> void:
	var file: ConfigFile = _load()
	file.set_value(section, key, value)
	if file.save(path) != OK:
		push_warning("Could not save the %s setting" % section)


## Empty if there is no usable file yet.
func _load() -> ConfigFile:
	var file: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(path):
		file.load(path)
	return file
