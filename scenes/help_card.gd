class_name HelpCard
extends ColorRect
## "How to play", a few pages long. The examples are small boards set up with the
## real rules, and every number comes from the data files or Formulas, so neither
## can drift away from the game. It never touches the battle being played.

## The player closed it. A restart only hides it.
signal closed

const TEXT_SIZE: int = 17
const GOLD: Color = Color("ffe08a")
const LINE_SPACING: int = 3
const BUTTON_HEIGHT: float = 50.0
const GAP: float = 6.0
const TILE: float = 46.0


## One step down the page: a label or a picture, or a picture with a label beside it.
class Block:
	extends RefCounted
	var picture: Control
	var label: Label


class Page:
	extends Control
	var title: String
	var blocks: Array[Block] = []


var pages: Array[Page] = []
## Which page is open, from 0.
var current: int = 0
var back_button: Button
var close_button: Button
var next_button: Button
## Where the pages may draw, between the title and the buttons.
var content_area: Rect2 = Rect2()
var _progress: Label = Label.new()
var _title: Label = Label.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color("10141f")
	_progress.add_theme_font_size_override("font_size", 15)
	_progress.modulate = Color(1, 1, 1, 0.7)
	_title.add_theme_font_size_override("font_size", 23)
	_title.modulate = GOLD
	for label: Label in [_progress, _title]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	_build_goal()
	_build_moving()
	_build_forecast()
	_build_striking_back()
	_build_terrain()
	_build_danger_and_undo()
	back_button = BattleScreen.make_button(self, "Back", func() -> void: show_page(current - 1))
	close_button = BattleScreen.make_button(self, "Close", close)
	next_button = BattleScreen.make_button(self, "Next", func() -> void: show_page(current + 1))
	hide()


func open() -> void:
	show_page(0)
	show()


func close() -> void:
	closed.emit()
	hide()


func show_page(index: int) -> void:
	current = clampi(index, 0, pages.size() - 1)
	for i: int in pages.size():
		pages[i].visible = i == current
	_progress.text = "How to play: %d of %d" % [current + 1, pages.size()]
	_title.text = pages[current].title
	back_button.disabled = current == 0
	next_button.disabled = current == pages.size() - 1


func layout(safe: Rect2, width: float) -> void:
	var left: float = safe.get_center().x - width / 2.0
	var top: float = safe.position.y + GAP
	_place(_progress, Rect2(left, top, width, 22.0))
	_place(_title, Rect2(left, top + 22.0, width, 34.0))
	var button_y: float = safe.end.y - BUTTON_HEIGHT - GAP
	# The buttons keep their places, so tapping Next quickly never closes the card.
	var button_width: float = (width - 2.0 * GAP) / 3.0
	var x: float = left
	for button: Button in [back_button, close_button, next_button]:
		_place(button, Rect2(x, button_y, button_width, BUTTON_HEIGHT))
		x += button_width + GAP
	var content_top: float = top + 62.0
	content_area = Rect2(left, content_top, width, button_y - GAP - content_top)
	for page: Page in pages:
		_place(page, content_area)
		_layout_page(page)


## Spreads the blocks down the page, with more room between them on tall screens.
func _layout_page(page: Page) -> void:
	var width: float = page.size.x
	var heights: Array[float] = []
	var total: float = 0.0
	for block: Block in page.blocks:
		var height: float = 0.0 if block.picture == null else block.picture.size.y
		if block.label != null:
			height = maxf(height, _text_height(block.label, width - _indent(block)))
		heights.append(height)
		total += height
	var gap: float = clampf((page.size.y - total) / (page.blocks.size() + 1), GAP, 26.0)
	var y: float = gap
	for i: int in page.blocks.size():
		var block: Block = page.blocks[i]
		if block.picture != null:
			var side: float = 0.0 if block.label != null else (width - block.picture.size.x) / 2.0
			block.picture.position = Vector2(side, y + (heights[i] - block.picture.size.y) / 2.0)
		if block.label != null:
			var indent: float = _indent(block)
			_place(block.label, Rect2(indent, y, width - indent, heights[i]))
		y += heights[i] + gap


func _indent(block: Block) -> float:
	return 0.0 if block.picture == null else block.picture.size.x + 12.0


## Wrapped text only knows its height once it has its final width.
func _text_height(label: Label, width: float) -> float:
	label.size.x = width
	var lines: int = label.get_line_count()
	return lines * label.get_line_height() + (lines - 1) * LINE_SPACING \
		+ label.get_theme_stylebox("normal").get_minimum_size().y


# --- The pages ---

func _build_goal() -> void:
	var page: Page = _add_page("The goal")
	_add(page, _board(["......"] as Array[String], [
		_unit("maris", BattleUnit.Team.STUDENTS, Vector2i(0, 0)),
		_unit("odo", BattleUnit.Team.STUDENTS, Vector2i(1, 0)),
		_unit("raider_lance", BattleUnit.Team.ENEMIES, Vector2i(4, 0)),
		_unit("raider_sword_a", BattleUnit.Team.ENEMIES, Vector2i(5, 0))] as Array[BattleUnit]))
	_add(page, null, "You lead the students, who are round and blue. The enemies are square and red. The bar under each one is its health, called HP. At 0 HP it falls.")
	_add(page, null, "You win when every enemy has fallen.")
	_add(page, null, "You lose when all of your students have fallen. A fallen student does not come back in this battle.")
	_add(page, null, "You go first, then the enemies. Your turn ends when all of your students have acted, or when you tap End turn and then Confirm.")


func _build_moving() -> void:
	var page: Page = _add_page("Moving and attacking")
	var maris: BattleUnit = _unit("maris", BattleUnit.Team.STUDENTS, Vector2i(1, 0))
	var walking: BoardView = _board([".....", "....."] as Array[String], [maris] as Array[BattleUnit])
	walking.selected = maris
	for tile: Vector2i in walking.battle.destinations(maris):
		if tile != maris.tile:
			walking.destinations.append(tile)
	_add(page, walking)
	_add(page, null, "Tap a student, then tap a blue tile to move there. You can also stay where you are.")
	var fighter: BattleUnit = _unit("maris", BattleUnit.Team.STUDENTS, Vector2i(1, 0))
	var fighting: BoardView = _board(["...."] as Array[String], [fighter,
		_unit("raider_lance", BattleUnit.Team.ENEMIES, Vector2i(2, 0))] as Array[BattleUnit])
	fighting.selected = fighter
	for target: BattleUnit in fighting.battle.targets_from(fighter, fighter.tile):
		fighting.targets.append(target.tile)
	_add(page, fighting)
	_add(page, null, "Yellow corners mark enemies in range. Tap one to see the forecast, then tap it again to attack. If there is nobody to attack, tap Wait.")
	_add(page, null, "Each turn, a student can move once, then attack or wait. Range is counted up, down, left and right, not diagonally.")


func _build_forecast() -> void:
	var page: Page = _add_page("The forecast")
	var board: BoardView = _example_fight()
	_add(page, board)
	var attacker: BattleUnit = board.battle.units[0]
	var defender: BattleUnit = board.battle.units[1]
	var plan: Combat.Forecast = Combat.forecast(attacker, defender, board.battle.grid, attacker.tile)
	_add_framed(page, "%s\n%s" % [
		BattleScreen.odds_text(attacker, plan.attacker), BattleScreen.odds_text(defender, plan.defender)])
	_add(page, null, "The first tap on an enemy only shows what could happen. Nothing is decided until you tap it again.")
	_add(page, null, "Damage: the HP each hit takes away. \"x2\" after it means two attacks.")
	_add(page, null, "Hit: how likely each attack is to land.")
	_add(page, null, "Crit: how likely a hit is to be critical, for %d times the damage." % Formulas.CRIT_MULTIPLIER)


func _build_striking_back() -> void:
	var page: Page = _add_page("Striking back")
	var board: BoardView = _example_fight()
	_add(page, board)
	_add_framed(page, _order_text(board.battle))
	_add(page, null, "Whoever is attacked strikes back, if the attacker is within its own range.")
	_add(page, null, "A unit attacks twice if it has at least %d more Speed than its opponent." % Formulas.DOUBLE_ATTACK_SPEED_LEAD)
	var pell: BattleUnit = _unit("pell", BattleUnit.Team.STUDENTS, Vector2i(0, 0))
	var foe: BattleUnit = _unit("raider_sword_a", BattleUnit.Team.ENEMIES, Vector2i(pell.weapon.max_range, 0))
	var apart: BoardView = _board([".".repeat(pell.weapon.max_range + 1)] as Array[String], [pell, foe] as Array[BattleUnit])
	apart.selected = pell
	apart.aimed = foe.tile
	_add(page, apart)
	var plan: Combat.Forecast = Combat.forecast(pell, foe, apart.battle.grid, pell.tile)
	_add(page, null, "%s attacks from %d tiles away. This enemy's range is %s, so it %s strike back." % [
		pell.name, pell.weapon.max_range, BattleScreen.range_text(foe.weapon),
		"cannot" if plan.defender.attacks == 0 else "can"])


func _build_terrain() -> void:
	var page: Page = _add_page("Special tiles")
	var by_symbol: Dictionary[String, Terrain] = GameData.load_terrain()
	for symbol: String in by_symbol:
		var text: String = terrain_text(by_symbol[symbol])
		if text != "":
			var tile: BoardView = _board([symbol] as Array[String], [] as Array[BattleUnit], 64.0)
			_add(page, tile, "%s: %s" % [by_symbol[symbol].name, text])
	_add(page, null, "These work the same way for both sides. With no student selected, tap an empty tile to read what it does.")


func _build_danger_and_undo() -> void:
	var page: Page = _add_page("Danger and Undo")
	var board: BoardView = _board([".......", ".......", "......."] as Array[String], [
		_unit("raider_lance", BattleUnit.Team.ENEMIES, Vector2i(0, 0)),
		_unit("quill", BattleUnit.Team.STUDENTS, Vector2i(6, 2))] as Array[BattleUnit])
	board.danger = board.battle.threatened_tiles(BattleUnit.Team.ENEMIES)
	_add(page, board)
	_add(page, _button_picture("Danger"), "Puts red stripes on every tile the enemies could attack on their next turn. Tap it again to hide them.")
	_add(page, null, "To see what one enemy can reach, tap that enemy while no student is selected.")
	_add(page, _button_picture("Undo"), "Takes back the selected student's move, as long as that student has not attacked or waited yet.")
	_add(page, _button_picture("Help"), "Opens these pages again during your turn.")


## What a kind of tile does, in whole sentences. Empty if it does nothing.
static func terrain_text(terrain: Terrain) -> String:
	if not terrain.passable:
		return "Nobody can walk through it, but bows and magic can reach past it."
	var notes: Array[String] = []
	if terrain.move_cost > 1:
		notes.append("Entering it uses %d movement instead of 1." % terrain.move_cost)
	if terrain.avoid > 0:
		notes.append("Attacks on a unit here have %d%% taken off their hit chance." % terrain.avoid)
	if terrain.defense > 0:
		notes.append("A unit here has +%d defense, but not against magic." % terrain.defense)
	if terrain.heal_percent > 0:
		notes.append("It also heals %d%% of full HP as that side's turn starts." % terrain.heal_percent \
			if not notes.is_empty() else "It heals %d%% of full HP as that side's turn starts." % terrain.heal_percent)
	return " ".join(notes)


## Who strikes when, one blow to a line, in the order the rules give.
func _order_text(battle: Battle) -> String:
	var attacker: BattleUnit = battle.units[0]
	var defender: BattleUnit = battle.units[1]
	var lines: Array[String] = []
	var struck: Array[bool] = []
	for by_attacker: bool in Combat.forecast(attacker, defender, battle.grid, attacker.tile).order:
		lines.append("%d. %s %s%s" % [lines.size() + 1, attacker.name if by_attacker else defender.name,
			"attacks" if by_attacker else "strikes back", " again" if by_attacker in struck else ""])
		struck.append(by_attacker)
	return "\n".join(lines)


# --- Parts of a page ---

func _add_page(title: String) -> Page:
	var page: Page = Page.new()
	page.title = title
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.hide()
	add_child(page)
	pages.append(page)
	return page


func _add(page: Page, picture: Control, text: String = "") -> Label:
	var block: Block = Block.new()
	block.picture = picture
	if picture != null:
		page.add_child(picture)
	if text != "":
		block.label = Label.new()
		block.label.text = text
		block.label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		block.label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block.label.add_theme_font_size_override("font_size", TEXT_SIZE)
		block.label.add_theme_constant_override("line_spacing", LINE_SPACING)
		page.add_child(block.label)
	page.blocks.append(block)
	return block.label


## Text in a box, for words that are part of an example.
func _add_framed(page: Page, text: String) -> void:
	var label: Label = _add(page, null, text)
	label.add_theme_font_size_override("font_size", 15)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("222838")
	box.set_corner_radius_all(8)
	box.set_content_margin_all(8.0)
	label.add_theme_stylebox_override("normal", box)


func _unit(id: String, team: BattleUnit.Team, tile: Vector2i) -> BattleUnit:
	var unit: BattleUnit = GameData.make_unit(id, team)
	unit.tile = tile
	return unit


## A small map drawn exactly like the real one. It ignores taps.
func _board(rows: Array[String], units: Array[BattleUnit], tile_size: float = TILE) -> BoardView:
	var board: BoardView = BoardView.new()
	board.battle = Battle.new(BattleGrid.from_rows(rows, GameData.load_terrain()), units, 1)
	board.tile_size = tile_size
	board.size = Vector2(board.battle.grid.width, board.battle.grid.height) * tile_size
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return board


## A student aiming at the enemy beside them.
func _example_fight() -> BoardView:
	var attacker: BattleUnit = _unit("maris", BattleUnit.Team.STUDENTS, Vector2i(0, 0))
	var defender: BattleUnit = _unit("raider_lance", BattleUnit.Team.ENEMIES, Vector2i(1, 0))
	var board: BoardView = _board([".."] as Array[String], [attacker, defender] as Array[BattleUnit])
	board.selected = attacker
	board.aimed = defender.tile
	return board


## Looks like one of the game's buttons, but is only a picture.
func _button_picture(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 15)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("34405e")
	box.set_corner_radius_all(10)
	label.add_theme_stylebox_override("normal", box)
	label.size = Vector2(64.0, 46.0)
	return label


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
