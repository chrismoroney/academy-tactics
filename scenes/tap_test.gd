extends Control
## Step 2 check: one tappable square, to prove both builds work on the phone.
## It also saves the tap count, to prove saving works on each build.

const SAVE_PATH: String = "user://tap_test.cfg"
const SQUARE_SIZE: float = 200.0
const COLOR_A: Color = Color("3b82c4")
const COLOR_B: Color = Color("e0912f")

var _taps: int = 0
var _square: Button
var _title: Label
var _info: Label


func _ready() -> void:
	_title = _make_label("Tap the square", 28)
	_info = _make_label("", 17)
	_square = Button.new()
	_square.focus_mode = Control.FOCUS_NONE
	_square.add_theme_font_size_override("font_size", 64)
	_square.pressed.connect(_on_square_pressed)
	add_child(_square)
	_load_taps()
	_refresh()
	resized.connect(_layout)
	_layout()


func _make_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	add_child(label)
	return label


## Safe area (inside the notch and home bar) in this scene's coordinates.
func _safe_rect() -> Rect2:
	var full: Rect2 = Rect2(Vector2.ZERO, size)
	if not OS.has_feature("ios"):
		return full
	var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		return full
	var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	var to_scene: Vector2 = size / window_size
	return Rect2(safe.position * to_scene, safe.size * to_scene).intersection(full)


func _layout() -> void:
	var safe: Rect2 = _safe_rect()
	_title.position = safe.position + Vector2(0.0, 24.0)
	_title.size = Vector2(safe.size.x, 40.0)
	_square.size = Vector2(SQUARE_SIZE, SQUARE_SIZE)
	_square.position = safe.get_center() - _square.size / 2.0
	_info.size = Vector2(safe.size.x, 60.0)
	_info.position = Vector2(safe.position.x, safe.end.y - 84.0)


func _on_square_pressed() -> void:
	_taps += 1
	var config: ConfigFile = ConfigFile.new()
	config.set_value("test", "taps", _taps)
	var error: Error = config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save tap count: %s" % error_string(error))
	_refresh()


func _load_taps() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		_taps = config.get_value("test", "taps", 0)


func _refresh() -> void:
	_square.text = str(_taps)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = COLOR_A if _taps % 2 == 0 else COLOR_B
	box.set_corner_radius_all(20)
	for state: String in ["normal", "hover", "pressed"]:
		_square.add_theme_stylebox_override(state, box)
	var build: String = "Web" if OS.has_feature("web") else OS.get_name()
	var battle: Battle = GameData.load_battle("first_battle", 1)
	_info.text = "%s build, version %s\nBattle data: %d students, %d enemies" % [
		build, ProjectSettings.get_setting("application/config/version"),
		battle.living(BattleUnit.Team.STUDENTS).size(), battle.living(BattleUnit.Team.ENEMIES).size()]
