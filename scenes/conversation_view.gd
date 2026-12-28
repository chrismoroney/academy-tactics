class_name ConversationView
extends Control
## Students talking before and after a battle, one line at a time. A tap finishes
## the line or moves on; Skip ends the scene.

const LETTERS_PER_SECOND: float = 45.0
## Weapons are put away here, and the arm hangs down.
const ARM_AT_EASE: float = deg_to_rad(86.0)

var tapped: bool = false
var skipped: bool = false
var skip_button: Button
var speaker_id: String = ""
var _names: Dictionary[String, String] = {}
var _pictures: Dictionary[String, Texture2D] = {}
## Who stands on the left and on the right.
var _standing: Array[String] = ["", ""]
var _last_spot: int = 1
var _moods: Dictionary[String, String] = {}
var _evening: bool = false
var _run: int = 0
var _time: float = 0.0
var _safe: Rect2 = Rect2()
var _box: Panel = Panel.new()
var _place_label: Label = Label.new()
var _name: Label = Label.new()
var _line: Label = Label.new()
var _hint: Label = Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("131826f2")
	style.border_color = Color("e6bd5a")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	_box.add_theme_stylebox_override("panel", style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var sizes: Dictionary[Label, int] = {_place_label: 16, _name: 17, _line: 19, _hint: 14}
	for label: Label in sizes:
		label.add_theme_font_size_override("font_size", sizes[label])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(self if label == _place_label else _box).add_child(label)
	_place_label.add_theme_constant_override("outline_size", 6)
	_place_label.add_theme_color_override("font_outline_color", Color("131826"))
	_name.modulate = Color("e6bd5a")
	_hint.text = "Tap to continue"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hide()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed:
		tapped = true


func skip() -> void:
	skipped = true


## Plays a scene from data/conversations.json. False if it was closed meanwhile.
func play(scene: Dictionary, students: Array[BattleUnit], fallen: String, evening: bool) -> bool:
	close()
	var run: int = _run
	skipped = false
	_evening = evening
	_place_label.text = scene["place"]
	for unit: BattleUnit in students:
		_names[unit.id] = unit.name
	var lines: Array = scene["lines"]
	_cast(lines)
	show()
	for entry: Array in lines:
		speaker_id = entry[0]
		_stand(speaker_id)
		_moods[speaker_id] = entry[1]
		show_line(_names[speaker_id], (entry[2] as String).replace("{fallen}", fallen))
		_line.visible_characters = 0
		_hint.hide()
		tapped = false
		var shown: float = 0.0
		while not tapped and not skipped and shown < _line.text.length():
			await get_tree().process_frame
			if run != _run:
				return false
			shown += get_process_delta_time() * LETTERS_PER_SECOND
			_line.visible_characters = int(shown)
		_line.visible_characters = -1
		_hint.show()
		tapped = false
		while not tapped and not skipped:
			await get_tree().process_frame
			if run != _run:
				return false
		if skipped:
			break
	close()
	return true


func close() -> void:
	_run += 1
	_pictures.clear()
	_moods.clear()
	_standing = ["", ""]
	hide()


func show_line(speaker: String, text: String) -> void:
	_name.text = speaker
	_line.text = text


func line_fits() -> bool:
	return _line.get_line_count() * _line.get_line_height() <= _line.size.y


## Loads everyone's pictures up front, and starts with the first two speakers.
func _cast(lines: Array) -> void:
	for entry: Array in lines:
		var id: String = entry[0]
		if not _moods.has(id):
			_moods[id] = "calm"
			if "" in _standing:
				_standing[_standing.find("")] = id
		for picture: String in [entry[1], "calm", "empty_arm"]:
			var path: String = "res://assets/fighters/%s/%s.svg" % [id, picture]
			if not _pictures.has(path):
				_pictures[path] = load(path)


## A newcomer takes the place of whoever spoke less recently.
func _stand(id: String) -> void:
	if id not in _standing:
		_standing[1 - _last_spot] = id
	_last_spot = _standing.find(id)


func layout(safe: Rect2, width: float) -> void:
	_safe = safe
	var left: float = safe.get_center().x - width / 2.0
	_box.position = Vector2(left, safe.end.y - 176.0)
	_box.size = Vector2(width, 170.0)
	_name.position = Vector2(14, 8)
	_name.size = Vector2(width - 28.0, 24)
	_line.position = Vector2(14, 34)
	_line.size = Vector2(width - 28.0, 110)
	_hint.position = Vector2(14, 144)
	_hint.size = Vector2(width - 28.0, 20)
	_place_label.position = Vector2(left + 4.0, safe.position.y + 10.0)
	_place_label.size = Vector2(width - 100.0, 46)
	skip_button.position = Vector2(left + width - 82.0, safe.position.y + 6.0)
	skip_button.size = Vector2(82, 46)
	queue_redraw()


func _draw() -> void:
	_draw_place()
	var width: float = _box.size.x
	var zoom: float = minf(width / 560.0, (_box.position.y - _safe.position.y - 60.0) / 560.0)
	# The quiet one first, so the speaker is in front.
	for turn: int in 2:
		var spot: int = (1 - _last_spot) if turn == 0 else _last_spot
		var id: String = _standing[spot]
		if id == "":
			continue
		var alone: bool = _standing[1] == ""
		var speaking: bool = id == speaker_id
		var side: float = 0.0 if alone else (-1.0 if spot == 0 else 1.0)
		var grown: float = zoom * (1.0 if speaking else 0.94)
		var feet: Vector2 = Vector2(_box.position.x + width * (0.5 + 0.24 * side), _box.position.y + 170.0 * zoom)
		var place: Transform2D = Transform2D(0.0, Vector2(grown, grown), 0.0, feet)
		if side > 0.0:
			place.x = -place.x
		place.y *= 1.0 + 0.006 * sin(_time * 2.5 + spot * 2.0)
		var tint: Color = Color.WHITE if speaking else Color(0.55, 0.57, 0.68)
		draw_set_transform_matrix(place)
		draw_texture_rect(_pictures["res://assets/fighters/%s/%s.svg" % [id, _moods[id]]], DuelView.FIGURE, false, tint)
		draw_set_transform_matrix(place * Transform2D(ARM_AT_EASE, DuelView.SHOULDER))
		draw_texture_rect(_pictures["res://assets/fighters/%s/empty_arm.svg" % id], DuelView.ARM, false, tint)
	draw_set_transform(Vector2.ZERO)


## Dawn before the battle, dusk after it, with the academy on the hill.
func _draw_place() -> void:
	var high: Color = Color("2b2a55") if _evening else Color("3d5f93")
	var low: Color = Color("e58a5c") if _evening else Color("f3d9a8")
	var hill: Color = Color("33304f") if _evening else Color("56758a")
	var ground: Color = Color("3a4a3c") if _evening else Color("5f7f56")
	var horizon: float = _box.position.y - 70.0
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, horizon), Vector2(0, horizon)], [high, high, low, low])
	var middle: float = _safe.get_center().x
	draw_circle(Vector2(middle + 90.0, horizon - (50.0 if _evening else 90.0)), 34.0, Color("ffe9b8"))
	draw_circle(Vector2(middle - 60.0, horizon + 330.0), 440.0, hill)
	for tower: Vector3 in [Vector3(-150, 34, 150), Vector3(-104, 60, 96), Vector3(-34, 40, 190), Vector3(16, 70, 110), Vector3(94, 30, 140)]:
		var top: float = horizon - 60.0 - tower.z
		draw_rect(Rect2(middle + tower.x, top, tower.y, tower.z + 60.0), hill.darkened(0.12))
		draw_colored_polygon([Vector2(middle + tower.x - 6.0, top), Vector2(middle + tower.x + tower.y / 2.0, top - 44.0),
			Vector2(middle + tower.x + tower.y + 6.0, top)], hill.darkened(0.3))
		draw_rect(Rect2(middle + tower.x + tower.y / 2.0 - 4.0, top + 18.0, 8.0, 14.0), Color("ffd98a"))
	draw_rect(Rect2(0, horizon, size.x, size.y - horizon), ground)
