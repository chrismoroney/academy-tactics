class_name BattleSummary
extends Control
## The table on the result screen: what each student did, and the standout.
## The numbers and the choice of standout come from BattleRecord.

const HEADINGS: Array[String] = ["Student", "Damage\ndealt", "Enemies\ndefeated", "Damage\ntaken", "At the\nend"]
const HEADING_HEIGHT: float = 42.0
const ROW_HEIGHT: float = 25.0
const STANDOUT_HEIGHT: float = 30.0
const GOLD: Color = Color("ffe08a")
const FAINT: Color = Color("b4bccf")

var standout_label: Label
var note_label: Label
## One list of labels per line of the table, headings first.
var rows: Array[Array] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	standout_label = _make_label("", 18, GOLD)
	note_label = _make_label("Incomplete: this battle began before fights were counted, so earlier ones are missing.", 14, FAINT)
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func show_battle(battle: Battle) -> void:
	for row: Array in rows:
		for cell: Label in row:
			cell.free()
	rows.clear()
	var students: Array[BattleUnit] = battle.units.filter(
		func(unit: BattleUnit) -> bool: return unit.team == BattleUnit.Team.STUDENTS)
	var standout: BattleUnit = battle.record.standout(students)
	standout_label.visible = standout != null
	standout_label.text = "" if standout == null else "Standout: %s" % standout.name
	note_label.visible = not battle.record.complete
	_add_row(HEADINGS, 14, FAINT)
	for unit: BattleUnit in students:
		var counts: BattleRecord.Tally = battle.record.tally(unit)
		_add_row([unit.name, str(counts.dealt), str(counts.defeated), str(counts.taken),
			"Standing" if unit.is_alive() else "Fell"], 16, GOLD if unit == standout else Color.WHITE)


## Arranges everything for this width and returns the height it takes.
func layout(width: float) -> float:
	var y: float = 0.0
	if standout_label.visible:
		_place(standout_label, Rect2(0.0, y, width, STANDOUT_HEIGHT))
		y += STANDOUT_HEIGHT
	for row: Array in rows:
		var height: float = HEADING_HEIGHT if row == rows[0] else ROW_HEIGHT
		var column: float = width / row.size()
		for i: int in row.size():
			_place(row[i], Rect2(i * column, y, column, height))
		y += height
	if note_label.visible:
		# Width first, then count the lines: wrapped text only knows its height
		# once it has been wrapped to its final width.
		note_label.size.x = width
		var note_height: float = note_label.get_line_count() * note_label.get_line_height() + 4.0
		_place(note_label, Rect2(0.0, y, width, note_height))
		y += note_height
	size = Vector2(width, y)
	return y


func _add_row(texts: Array[String], font_size: int, color: Color) -> void:
	var row: Array[Label] = []
	for text: String in texts:
		row.append(_make_label(text, font_size, color))
	rows.append(row)


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
