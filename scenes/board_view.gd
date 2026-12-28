class_name BoardView
extends Control
## Draws the map and units with simple shapes, and reports which tile was tapped.
## Teams differ by shape as well as color: students are round, enemies are square.

signal tile_tapped(tile: Vector2i)

const NOWHERE: Vector2i = Vector2i(-1, -1)
const GRID_LINE: Color = Color("171c2b")
const GROUND: Dictionary[String, Color] = {
	"plain": Color("5f7f56"), "forest": Color("3f6345"), "wall": Color("50535f"), "fort": Color("8c7a58")}
const STUDENT: Color = Color("2f6fb5")
const ENEMY: Color = Color("b23b34")
const DONE: Color = Color("6b6f7a")
const MOVE_MARK: Color = Color("9fd3ff")
const TARGET_MARK: Color = Color("ffd34d")

var battle: Battle
var tile_size: float = 48.0
var selected: BattleUnit
var destinations: Array[Vector2i] = []
var targets: Array[Vector2i] = []
var aimed: Vector2i = NOWHERE
## HP to draw while a fight plays out blow by blow. Missing units show real HP.
var shown_hp: Dictionary[BattleUnit, int] = {}
## Tiles the enemies could attack, drawn as red stripes.
var danger: Array[Vector2i] = []

# Animation. Offsets are in tiles; flash and shrink go from 0 to 1.
var offsets: Dictionary[BattleUnit, Vector2] = {}
var flash: Dictionary[BattleUnit, float] = {}
var shrink: Dictionary[BattleUnit, float] = {}
var float_text: String = ""
var float_tile: Vector2i
var float_rise: float = 0.0
var float_color: Color = Color.WHITE


func tile_rect(tile: Vector2i) -> Rect2:
	return Rect2(Vector2(tile) * tile_size, Vector2(tile_size, tile_size))


func clear_marks() -> void:
	selected = null
	destinations.clear()
	targets.clear()
	aimed = NOWHERE
	queue_redraw()


func clear_effects() -> void:
	shown_hp.clear()
	offsets.clear()
	flash.clear()
	shrink.clear()
	float_text = ""
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var tile: Vector2i = Vector2i((click.position / tile_size).floor())
	if battle != null and battle.grid.contains(tile):
		tile_tapped.emit(tile)


func _draw() -> void:
	if battle == null:
		return
	for y: int in battle.grid.height:
		for x: int in battle.grid.width:
			_draw_ground(Vector2i(x, y))
	for tile: Vector2i in danger:
		_draw_stripes(tile_rect(tile).grow(-1.0))
	for tile: Vector2i in destinations:
		var rect: Rect2 = tile_rect(tile)
		draw_rect(rect.grow(-2.0), Color(MOVE_MARK, 0.35))
		draw_circle(rect.get_center(), tile_size * 0.09, MOVE_MARK)
	for unit: BattleUnit in battle.units:
		if shown_hp.get(unit, unit.hp) > 0 or shrink.has(unit):
			_draw_unit(unit)
	for tile: Vector2i in targets:
		_draw_corners(tile_rect(tile).grow(-2.0), TARGET_MARK, 3.0)
	if aimed != NOWHERE:
		var rect: Rect2 = tile_rect(aimed)
		draw_rect(rect.grow(1.5), TARGET_MARK, false, 3.0)
	_draw_float()


func _draw_ground(tile: Vector2i) -> void:
	var rect: Rect2 = tile_rect(tile)
	var terrain: String = battle.grid.terrain_at(tile).id
	var s: float = tile_size
	var o: Vector2 = rect.position
	draw_rect(rect, GRID_LINE)
	draw_rect(rect.grow(-1.0), GROUND.get(terrain, Color.MAGENTA))
	match terrain:
		"forest":
			for spot: Vector2 in [Vector2(0.27, 0.5), Vector2(0.73, 0.5), Vector2(0.5, 0.92)]:
				var foot: Vector2 = o + spot * s
				draw_colored_polygon(PackedVector2Array([
					foot + Vector2(-0.19, 0.0) * s, foot + Vector2(0.0, -0.4) * s, foot + Vector2(0.19, 0.0) * s]),
					Color("213f2b"))
		"wall":
			for row: int in 3:
				var top: float = 0.06 + row * 0.3
				var shift: float = 0.0 if row % 2 == 0 else -0.22
				for column: int in 3:
					var left: float = maxf(0.05, 0.05 + shift + column * 0.46)
					var right: float = minf(0.95, 0.05 + shift + column * 0.46 + 0.42)
					if right > left:
						draw_rect(Rect2(o + Vector2(left, top) * s, Vector2(right - left, 0.26) * s), Color("868a98"))
		"fort":
			var stone: Color = Color("d9c79c")
			draw_rect(Rect2(o + Vector2(0.1, 0.3) * s, Vector2(0.8, 0.6) * s), stone, false, 3.0)
			for i: int in 3:
				draw_rect(Rect2(o + Vector2(0.1 + i * 0.31, 0.08) * s, Vector2(0.18, 0.22) * s), stone)


func _draw_unit(unit: BattleUnit) -> void:
	var s: float = tile_size
	# Draw around the origin, so moving and shrinking are one transform.
	var scale_now: float = 1.0 - shrink.get(unit, 0.0)
	var center: Vector2 = tile_rect(unit.tile).get_center() + offsets.get(unit, Vector2.ZERO) * s
	draw_set_transform(center, 0.0, Vector2(scale_now, scale_now))
	var rect: Rect2 = Rect2(-0.5 * s, -0.5 * s, s, s)
	var middle: Vector2 = rect.position + Vector2(0.5, 0.42) * s
	var fill: Color = STUDENT if unit.team == BattleUnit.Team.STUDENTS else ENEMY
	var fighting: bool = unit == selected or shown_hp.has(unit)
	if unit.has_acted and unit.team == battle.phase and not fighting:
		fill = DONE
	fill = fill.lerp(Color.WHITE, flash.get(unit, 0.0))
	var outline: Color = Color.WHITE if unit == selected else Color("10131c")
	var border: float = 0.07 * s if unit == selected else 0.04 * s
	if unit.team == BattleUnit.Team.STUDENTS:
		draw_circle(middle, 0.36 * s + border, outline, true, -1.0, true)
		draw_circle(middle, 0.36 * s, fill, true, -1.0, true)
	else:
		var box: Rect2 = Rect2(middle - Vector2(0.33, 0.33) * s, Vector2(0.66, 0.66) * s)
		draw_rect(box.grow(border), outline)
		draw_rect(box, fill)
	_draw_class_icon(unit.class_id, middle, 0.24 * s)
	# HP: a bar plus the number.
	var hp: int = shown_hp.get(unit, unit.hp)
	var bar: Rect2 = Rect2(rect.position + Vector2(0.06, 0.76) * s, Vector2(0.88, 0.22) * s)
	draw_rect(bar, Color("10131c"))
	var ratio: float = float(hp) / unit.max_hp
	draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2((bar.size.x - 2.0) * ratio, bar.size.y - 2.0)),
		Color("3f8f4a") if ratio > 0.5 else Color("a86a12") if ratio > 0.25 else Color("b02a2a"))
	var font_size: int = int(0.25 * s)
	draw_string(ThemeDB.fallback_font, Vector2(bar.position.x, bar.end.y - 0.035 * s), str(hp),
		HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, font_size, Color.WHITE)
	draw_set_transform(Vector2.ZERO)


func _draw_stripes(rect: Rect2) -> void:
	draw_rect(rect, Color(0.85, 0.15, 0.1, 0.22))
	var side: float = rect.size.x
	for i: int in range(1, 6):
		var along: float = side * i / 3.0
		draw_line(rect.position + Vector2(minf(along, side), maxf(0.0, along - side)),
			rect.position + Vector2(maxf(0.0, along - side), minf(along, side)), Color(1.0, 0.35, 0.28, 0.75), 1.5)


## The damage number or "Miss" rising from a unit.
func _draw_float() -> void:
	if float_text.is_empty():
		return
	var font_size: int = int(0.46 * tile_size)
	var width: float = 2.0 * tile_size
	var at: Vector2 = tile_rect(float_tile).get_center() + Vector2(-width / 2.0, (0.1 - 0.45 * float_rise) * tile_size)
	at.x = clampf(at.x, -0.5 * tile_size, battle.grid.width * tile_size - 1.5 * tile_size)
	at.y = maxf(at.y, font_size)
	draw_string_outline(ThemeDB.fallback_font, at, float_text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 8, Color("10131c"))
	draw_string(ThemeDB.fallback_font, at, float_text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, float_color)


func _draw_class_icon(class_id: String, c: Vector2, r: float) -> void:
	var ink: Color = Color.WHITE
	var w: float = r * 0.24
	match class_id:
		"sword":
			draw_line(c + Vector2(-0.7, 0.7) * r, c + Vector2(0.9, -0.9) * r, ink, w, true)
			draw_line(c + Vector2(-0.75, -0.05) * r, c + Vector2(0.05, 0.75) * r, ink, w, true)
		"lance":
			draw_line(c + Vector2(0.0, 1.1) * r, c + Vector2(0.0, -0.4) * r, ink, w, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-0.42, -0.3) * r,
				c + Vector2(0.0, -1.2) * r, c + Vector2(0.42, -0.3) * r]), ink)
		"archer":
			draw_arc(c + Vector2(-0.4, 0.0) * r, r, -PI / 2.0, PI / 2.0, 16, ink, w, true)
			draw_line(c + Vector2(-0.4, -1.0) * r, c + Vector2(-0.4, 1.0) * r, ink, w * 0.6, true)
			draw_line(c + Vector2(-0.9, 0.0) * r, c + Vector2(1.1, 0.0) * r, ink, w * 0.8, true)
		"mage":
			var star: PackedVector2Array = []
			for i: int in 10:
				var reach: float = 1.1 if i % 2 == 0 else 0.45
				star.append(c + Vector2.UP.rotated(i * PI / 5.0) * reach * r)
			draw_colored_polygon(star, ink)


func _draw_corners(rect: Rect2, color: Color, thickness: float) -> void:
	var arm: float = rect.size.x * 0.28
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var point: Vector2 = rect.position + corner * rect.size
		draw_line(point, point + Vector2(arm * (1.0 - 2.0 * corner.x), 0.0), color, thickness)
		draw_line(point, point + Vector2(0.0, arm * (1.0 - 2.0 * corner.y)), color, thickness)
