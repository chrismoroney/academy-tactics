class_name SpeechBanner
extends Control
## A portrait with a spoken line across the middle of the map. A tap skips it.

var skipped: bool = false
## At the bottom of the map instead of the middle, to keep the fighters in view.
var at_bottom: bool = false
var _area: Rect2 = Rect2()
var _box: Panel = Panel.new()
var _portrait: TextureRect = TextureRect.new()
var _name: Label = Label.new()
var _line: Label = Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("131826f2")
	style.border_color = Color("e6bd5a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	_box.add_theme_stylebox_override("panel", style)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_name.add_theme_font_size_override("font_size", 15)
	_name.modulate = Color("e6bd5a")
	_line.add_theme_font_size_override("font_size", 18)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_box)
	for part: Control in [_portrait, _name, _line]:
		_box.add_child(part)
	for part: Control in [_box, _portrait, _name, _line]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func open(speaker: String, picture: Texture2D, line: String) -> void:
	skipped = false
	_name.text = speaker
	_portrait.texture = picture
	_line.text = line
	layout(_area)
	show()


func layout(area: Rect2) -> void:
	_area = area
	_box.position = Vector2(area.position.x, area.end.y - 136.0 if at_bottom else area.get_center().y - 66.0)
	_box.size = Vector2(area.size.x, 132.0)
	_portrait.position = Vector2(6, 6)
	_portrait.size = Vector2(120, 120)
	_name.position = Vector2(138, 8)
	_name.size = Vector2(area.size.x - 148.0, 22)
	_line.position = Vector2(138, 32)
	_line.size = Vector2(area.size.x - 148.0, 92)


func line_fits() -> bool:
	return _line.get_line_count() <= 3


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed:
		skipped = true
