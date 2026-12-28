class_name ProfileCard
extends ColorRect
## A full page about one character. Any tap closes it.

var _portrait: TextureRect = TextureRect.new()
var _name: Label = Label.new()
var _title: Label = Label.new()
var _text: Label = Label.new()
var _hint: Label = Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("10141ff5")
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_hint.text = "Tap to close"
	var sizes: Dictionary[Label, int] = {_name: 28, _title: 17, _text: 17, _hint: 15}
	for label: Label in sizes:
		label.add_theme_font_size_override("font_size", sizes[label])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if label != _text:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
	_title.modulate = Color("e6bd5a")
	_hint.modulate = Color(1, 1, 1, 0.6)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_portrait)
	hide()


func open(character: Character) -> void:
	_portrait.texture = character.portrait("calm")
	_name.text = character.full_name
	_title.text = character.title
	_text.text = "%s\n\nLikes: %s\nFears: %s" % [character.about, character.likes, character.fears]
	show()


func layout(safe: Rect2, width: float) -> void:
	var left: float = safe.get_center().x - width / 2.0
	var top: float = safe.position.y + 12.0
	var side: float = minf(220.0, safe.size.y * 0.34)
	_portrait.position = Vector2(safe.get_center().x - side / 2.0, top)
	_portrait.size = Vector2(side, side)
	_name.position = Vector2(left, top + side + 8.0)
	_name.size = Vector2(width, 38)
	_title.position = Vector2(left, top + side + 46.0)
	_title.size = Vector2(width, 24)
	_text.position = Vector2(left + 8.0, top + side + 82.0)
	_text.size = Vector2(width - 16.0, 250)
	_hint.position = Vector2(left, safe.end.y - 34.0)
	_hint.size = Vector2(width, 24)


func text_fits() -> bool:
	return _text.position.y + _text.get_line_count() * _text.get_line_height() <= _hint.position.y


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and not click.pressed:
		hide()
