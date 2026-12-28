class_name DuelView
extends Control
## The close-up of a fight: two fighters act out blows the rules already decided.
## It covers the map only, so Restart stays reachable. A tap skips the rest.
## Its functions return false if the duel was closed meanwhile.

# The same numbers as tools/draw_portraits.py, which draws the pictures.
const FIGURE: Rect2 = Rect2(-256, -740, 512, 760)
const SHOULDER: Vector2 = Vector2(62, -368)
const ARM: Rect2 = Rect2(-120, -256, 512, 512)
const CHEST: Vector2 = Vector2(0, -330)
## How each weapon's arm rests, winds up and strikes, in degrees, and how far its
## owner steps in, as a part of the scene's width.
const MOVES: Dictionary[String, Dictionary] = {
	"sword": {"rest": 30.0, "wind": -75.0, "strike": 75.0, "step": 0.24},
	"lance": {"rest": -62.0, "wind": -8.0, "strike": 0.0, "step": 0.13},
	"bow": {"rest": 45.0, "wind": 0.0, "strike": -4.0, "step": 0.0},
	"tome": {"rest": 25.0, "wind": -25.0, "strike": 0.0, "step": 0.0},
}
const MAGIC: Color = Color("ff9a4a")


class Fighter:
	extends RefCounted
	var unit: BattleUnit
	var pictures: Dictionary[String, Texture2D] = {}
	var terrain: String
	var side: float  # -1 stands on the left facing right, 1 the opposite
	var hp: float
	var mood: String = "calm"
	var arm: float
	var advance: float = 0.0
	var lift: float = 0.0
	var tilt: float = 0.0
	var fade: float = 1.0
	var flash: float = 0.0


var pace: float = 1.0
var skipped: bool = false
var _fighters: Array[Fighter] = []
var _run: int = 0
var _time: float = 0.0
var _shake: float = 0.0
var _burst: float = 1.0
var _burst_at: Vector2
var _burst_color: Color = Color.WHITE
var _text: String = ""
var _text_color: Color = Color.WHITE
var _text_owner: Fighter
var _text_rise: float = 0.0
var _shot: float = -1.0
var _shot_from: Fighter
var _shot_to: Fighter


func _ready() -> void:
	clip_contents = true
	hide()


func _process(delta: float) -> void:
	if visible:
		_time += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed:
		skipped = true


static func folder_for(unit: BattleUnit) -> String:
	var own: String = "res://assets/fighters/" + unit.id
	return own if ResourceLoader.exists(own + "/calm.svg") else "res://assets/fighters/raider_" + unit.class_id


## `hp` is what each had before the fight; the units themselves are already changed.
func open(attacker: BattleUnit, defender: BattleUnit, hp: Dictionary[BattleUnit, int], grid: BattleGrid) -> bool:
	close()
	skipped = false
	for unit: BattleUnit in [attacker, defender]:
		var fighter: Fighter = Fighter.new()
		fighter.unit = unit
		fighter.hp = hp[unit]
		fighter.side = -1.0 if unit.team == BattleUnit.Team.STUDENTS else 1.0
		fighter.terrain = grid.terrain_at(unit.tile).id
		fighter.arm = MOVES[unit.weapon.id]["rest"]
		for picture: String in ["calm", "hurt", "triumph", "arm"]:
			fighter.pictures[picture] = load("%s/%s.svg" % [folder_for(unit), picture])
		_fighters.append(fighter)
	show()
	return await _play(0.25, func(t: float) -> void:
		modulate.a = t
		for fighter: Fighter in _fighters:
			fighter.advance = -0.35 * (1.0 - t) * (1.0 - t))


func finish() -> bool:
	if not await _play(0.3, func(_t: float) -> void: pass):
		return false
	if not await _play(0.15, func(t: float) -> void: modulate.a = 1.0 - t):
		return false
	close()
	return true


func close() -> void:
	_run += 1
	_fighters.clear()
	_text = ""
	_shot = -1.0
	_shake = 0.0
	_burst = 1.0
	modulate.a = 1.0
	hide()


## The striker steps in, winds up and strikes or shoots.
func approach(striker: BattleUnit) -> bool:
	var fighter: Fighter = _fighter(striker)
	var move: Dictionary = MOVES[striker.weapon.id]
	var ranged: bool = is_zero_approx(move["step"])
	for other: Fighter in _fighters:
		other.mood = "calm"
	if not await _play(0.24, func(t: float) -> void:
		fighter.advance = move["step"] * 0.6 * t
		fighter.lift = -14.0 * sin(t * PI) if not ranged else 0.0
		fighter.tilt = -0.08 * t
		fighter.arm = lerpf(move["rest"], move["wind"], t)):
		return false
	if ranged:
		_shot_from = fighter
		_shot_to = _opponent(fighter)
		var shot_done: bool = await _play(0.22, func(t: float) -> void:
			fighter.arm = lerpf(move["wind"], move["strike"], minf(1.0, t * 3.0))
			fighter.tilt = 0.0
			_shot = t)
		_shot = -1.0
		return shot_done
	return await _play(0.1, func(t: float) -> void:
		fighter.advance = move["step"] * lerpf(0.6, 1.0, t)
		fighter.tilt = lerpf(-0.08, 0.12, t)
		fighter.arm = lerpf(move["wind"], move["strike"], t))


## The blow lands or misses, HP drains, and the striker steps back.
func land(striker: BattleUnit, strike: Combat.Strike) -> bool:
	var fighter: Fighter = _fighter(striker)
	var target: Fighter = _opponent(fighter)
	var move: Dictionary = MOVES[striker.weapon.id]
	var hp_before: float = target.hp
	var power: float = 1.6 if strike.crit else 1.0
	_text_owner = target
	_text = ("-%d%s" % [strike.damage, "!" if strike.crit else ""]) if strike.hit else "Miss"
	_text_color = Color("ffd34d") if strike.crit else Color.WHITE
	_burst_color = MAGIC if striker.weapon.magic else Color("fff3c4")
	_burst_at = _place(target) * CHEST
	if strike.hit:
		target.mood = "hurt"
	if not await _play(0.42, func(t: float) -> void:
		_text_rise = t
		target.hp = lerpf(hp_before, strike.target_hp_after, minf(1.0, t * 1.6))
		if strike.hit:
			_burst = t
			_shake = 7.0 * power * (1.0 - t) if strike.damage > 0 else 0.0
			target.flash = 1.0 - t
			target.advance = -0.05 * power * sin(t * PI)
			target.tilt = -0.14 * power * sin(t * PI)
		else:
			target.advance = -0.12 * sin(t * PI)
			target.lift = -26.0 * sin(t * PI)):
		return false
	var fell: bool = strike.target_hp_after == 0
	if fell:
		fighter.mood = "triumph"
	elif target.hp * 3.0 > target.unit.max_hp:
		target.mood = "calm"
	return await _play(0.4 if fell else 0.22, func(t: float) -> void:
		fighter.advance = move["step"] * (1.0 - t)
		fighter.tilt = lerpf(0.0 if is_zero_approx(move["step"]) else 0.12, 0.0, t)
		fighter.arm = lerpf(move["strike"], move["rest"], t)
		if fell:
			target.tilt = -1.3 * t * t
			target.fade = 1.0 - t * t
		elif t >= 1.0:
			_text = "")


func _fighter(unit: BattleUnit) -> Fighter:
	return _fighters[0] if _fighters[0].unit == unit else _fighters[1]


func _opponent(fighter: Fighter) -> Fighter:
	return _fighters[1] if _fighters[0] == fighter else _fighters[0]


## Calls `step` with 0 to 1 over the given time, or just 1 when skipping.
func _play(seconds: float, step: Callable) -> bool:
	var run: int = _run
	var passed: float = 0.0
	while pace > 0.0 and not skipped and passed < seconds * pace:
		step.call(passed / (seconds * pace))
		await get_tree().process_frame
		if run != _run:
			return false
		passed += get_process_delta_time()
	step.call(1.0)
	queue_redraw()
	return true


# --- Drawing ---

## From a fighter's own space, with its feet at zero and facing right.
func _place(fighter: Fighter) -> Transform2D:
	var zoom: float = minf(size.y * 0.67 / 760.0, size.x * 0.0012)
	var x: float = size.x * (0.5 + 0.28 * fighter.side - fighter.side * fighter.advance)
	return Transform2D(-fighter.side * fighter.tilt, Vector2(-fighter.side * zoom, zoom), 0.0,
		Vector2(x, size.y * 0.88 + fighter.lift))


func _draw() -> void:
	if _fighters.size() < 2:
		return
	var jolt: Vector2 = Vector2(sin(_time * 90.0), cos(_time * 73.0)) * _shake
	draw_set_transform(jolt)
	_draw_place()
	for fighter: Fighter in _fighters:
		_draw_fighter(fighter, jolt)
	draw_set_transform(jolt)
	if _shot >= 0.0:
		_draw_shot()
	if _burst < 1.0:
		_draw_burst()
	draw_set_transform(Vector2.ZERO)
	for fighter: Fighter in _fighters:
		_draw_plate(fighter)
	if _text != "":
		var at: Vector2 = Vector2(size.x * (0.5 + 0.25 * _text_owner.side), size.y * (0.3 - 0.05 * _text_rise))
		_draw_words(_text, at, 34, _text_color)


func _draw_place() -> void:
	var ground: float = size.y * 0.74
	draw_polygon([Vector2(-20, -20), Vector2(size.x + 20, -20), Vector2(size.x + 20, ground), Vector2(-20, ground)],
		[Color("35507c"), Color("35507c"), Color("c3d6cf"), Color("c3d6cf")])
	for fighter: Fighter in _fighters:
		var left: float = -20.0 if fighter.side < 0.0 else size.x / 2.0
		var half: float = size.x / 2.0 + 20.0
		var tone: Color = BoardView.GROUND[fighter.terrain]
		draw_rect(Rect2(left, ground - 26.0, half, 27.0), tone.darkened(0.35))
		if fighter.terrain == "forest":
			for i: int in 5:
				var x: float = left + half * (i + 0.5) / 5.0
				var tall: float = size.y * (0.34 + 0.07 * (i % 2))
				draw_colored_polygon([Vector2(x - 30, ground), Vector2(x, ground - tall), Vector2(x + 30, ground)],
					tone.darkened(0.25 + 0.15 * (i % 2)))
		elif fighter.terrain == "fort":
			draw_rect(Rect2(left, ground - 130.0, half, 131.0), Color("8f8a80"))
			for i: int in 6:
				draw_rect(Rect2(left + half * i / 6.0, ground - 150.0, half / 12.0, 21.0), Color("8f8a80"))
		draw_rect(Rect2(left, ground, half, size.y - ground + 20.0), tone)
		for i: int in 6:
			var spot: Vector2 = Vector2(left + half * fmod(i * 0.37 + 0.1, 1.0), ground + (size.y - ground) * fmod(i * 0.29 + 0.15, 1.0))
			draw_line(spot, spot + Vector2(14, 0), tone.darkened(0.2), 3.0)


func _draw_fighter(fighter: Fighter, jolt: Vector2) -> void:
	var place: Transform2D = _place(fighter)
	draw_set_transform(place.origin + jolt, 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, size.x * 0.13, Color(0, 0, 0, 0.3 * fighter.fade))
	# Breathing: the body stretches a little from the feet up.
	place.y *= 1.0 + 0.008 * sin(_time * 3.0 + fighter.side)
	place.origin += jolt
	var tint: Color = Color(1.0 + fighter.flash, 1.0 + fighter.flash * 0.6, 1.0 + fighter.flash * 0.6, fighter.fade)
	draw_set_transform_matrix(place)
	draw_texture_rect(fighter.pictures[fighter.mood], FIGURE, false, tint)
	draw_set_transform_matrix(place * Transform2D(deg_to_rad(fighter.arm), SHOULDER))
	draw_texture_rect(fighter.pictures["arm"], ARM, false, tint)


func _draw_shot() -> void:
	var from: Vector2 = _place(_shot_from) * Vector2(190, -368)
	var to: Vector2 = _place(_shot_to) * CHEST
	var at: Vector2 = from.lerp(to, _shot)
	var ahead: Vector2 = (to - from).normalized()
	if _shot_from.unit.weapon.magic:
		for i: int in 4:
			draw_circle(at - ahead * i * 12.0, 15.0 - i * 3.0, Color(MAGIC, 0.75 - i * 0.17))
		draw_circle(at, 7.0, Color.WHITE)
		return
	var side: Vector2 = ahead.orthogonal()
	draw_line(at - ahead * 24.0, at + ahead * 24.0, Color("2b1a22"), 6.0)
	draw_line(at - ahead * 24.0, at + ahead * 22.0, Color("d9b071"), 3.0)
	draw_colored_polygon([at + ahead * 34.0, at + ahead * 20.0 + side * 6.0, at + ahead * 20.0 - side * 6.0], Color("d5dee8"))


func _draw_burst() -> void:
	var color: Color = Color(_burst_color, 1.0 - _burst)
	var reach: float = size.x * 0.17
	draw_arc(_burst_at, reach * (0.3 + _burst), 0.0, TAU, 32, color, 5.0 * (1.0 - _burst) + 1.0)
	for i: int in 8:
		var way: Vector2 = Vector2.from_angle(i * TAU / 8.0 + 0.3)
		draw_line(_burst_at + way * reach * _burst, _burst_at + way * reach * (_burst + 0.4), color, 4.0)


func _draw_plate(fighter: Fighter) -> void:
	var width: float = size.x / 2.0 - 12.0
	var left: float = 6.0 if fighter.side < 0.0 else size.x / 2.0 + 6.0
	var team: Color = BoardView.STUDENT if fighter.side < 0.0 else BoardView.ENEMY
	draw_rect(Rect2(left, 6.0, width, 48.0), Color("131826e6"))
	draw_rect(Rect2(left, 6.0, width, 4.0), team)
	var font: Font = get_theme_default_font()
	draw_string(font, Vector2(left + 8.0, 29.0), fighter.unit.name, HORIZONTAL_ALIGNMENT_LEFT, width - 60.0, 15)
	draw_string(font, Vector2(left, 29.0), "%d/%d" % [ceili(fighter.hp), fighter.unit.max_hp], HORIZONTAL_ALIGNMENT_RIGHT, width - 8.0, 15)
	var part: float = fighter.hp / fighter.unit.max_hp
	draw_rect(Rect2(left + 8.0, 37.0, width - 16.0, 10.0), Color("3a2226"))
	draw_rect(Rect2(left + 8.0, 37.0, (width - 16.0) * part, 10.0), Color("4fbf67") if part > 1.0 / 3.0 else Color("e8963c"))


func _draw_words(words: String, middle: Vector2, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var at: Vector2 = middle - Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0, 0)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, Color("131826"))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
