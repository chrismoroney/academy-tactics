class_name BattleScreen
extends Control
## The playable battle: turns taps into requests to the rules and shows what
## happened. It never decides a rule itself.

const MAP_ID: String = "first_battle"
const COLUMN_WIDTH: float = 440.0
const HEADER_HEIGHT: float = 52.0
const BUTTON_HEIGHT: float = 50.0
const PANEL_HEIGHT: float = 170.0
const MARGIN: float = 6.0
const PORTRAIT_SIZE: float = 96.0
const RESULT_PORTRAIT_SIZE: float = 180.0
## The header's turn text always gets at least this much width.
const PHASE_WIDTH: float = 88.0
## The least room the wider words in the header need; the other buttons get 44.
const DANGER_WIDTH: float = 54.0
const SOUND_WIDTH: float = 49.0
const RESTART_WIDTH: float = 54.0
const HEADER_GAP: float = 3.0
## Lines left out when a fight is quick or skipped. Those about a fall are not.
const FIGHT_CHATTER: Array[String] = ["crit", "hurt", "defeat_enemy"]

## Multiplies every pause. Automated tests set it to 0.
var pace: float = 1.0
## Automated tests set this to imitate a notch and home bar.
var test_safe_rect: Rect2 = Rect2()
## Automated tests use their own file.
var save_path: String = "user://battle.json"

var battle: Battle
var board: BoardView
var sounds: SoundBox = SoundBox.new()
var settings: PlayerSettings = PlayerSettings.new()
## Show fights on the map instead of opening the close-up.
var quick_fights: bool = false
var restart_button: Button
var danger_button: Button
var sound_button: Button
var fights_button: Button
var help_button: Button
var next_button: Button
var undo_button: Button
var wait_button: Button
var end_button: Button
var again_button: Button
var result_screen: ColorRect
## What each student did, shown on the result screen.
var summary: BattleSummary = BattleSummary.new()
var characters: Dictionary[String, Character] = Character.load_all()
## The close-up shown while two units fight.
var duel: DuelView = DuelView.new()
var speech: SpeechBanner = SpeechBanner.new()
var profile: ProfileCard = ProfileCard.new()
var help: HelpCard = HelpCard.new()
## Until this is true, the help card opens by itself before a new battle.
var help_seen: bool = false
## The portrait beside the unit info. Tap it to read about the character.
var portrait_button: TextureButton = TextureButton.new()
## What has been said this battle, newest last, as "unit event".
var said: Array[String] = []

var _phase_label: Label
var _title: Label
var _details: Label
var _message: Label
var _result_title: Label
var _result_text: Label
var _result_portrait: TextureRect = TextureRect.new()
var _shown_character: Character
var _selected: BattleUnit
var _danger_on: bool = false
## How the current fight is shown. Changing the setting counts from the next one.
var _fight_is_quick: bool = false
var _info_area: Rect2 = Rect2()
## True while a fight or the enemy phase is playing out.
var _busy: bool = false
## Goes up on every restart, so anything still playing out knows to stop.
var _run: int = 0


func _ready() -> void:
	sounds.settings = settings
	add_child(sounds)
	quick_fights = settings.read("fights", "quick", false) == true
	help_seen = settings.read("help", "seen", false) == true
	board = BoardView.new()
	board.tile_tapped.connect(_on_tile_tapped)
	add_child(board)
	_phase_label = _make_label(self, 15)
	_title = _make_label(self, 17)
	_details = _make_label(self, 14)
	_message = _make_label(self, 15)
	_message.modulate = Color("ffe08a")
	portrait_button.ignore_texture_size = true
	portrait_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED
	portrait_button.focus_mode = Control.FOCUS_NONE
	portrait_button.pressed.connect(_on_portrait_pressed)
	add_child(portrait_button)
	restart_button = make_button(self, "Restart", _on_restart_pressed)
	danger_button = make_button(self, "Danger", _on_danger_pressed)
	sound_button = make_button(self, "", _on_sound_pressed)
	fights_button = make_button(self, "", _on_fights_pressed)
	help_button = make_button(self, "Help", _on_help_pressed)
	for button: Button in [restart_button, danger_button, sound_button, fights_button, help_button]:
		button.add_theme_font_size_override("font_size", 14)
	next_button = make_button(self, "Next", _on_next_pressed)
	undo_button = make_button(self, "Undo", _on_undo_pressed)
	wait_button = make_button(self, "Wait", _on_wait_pressed)
	end_button = make_button(self, "End turn", _on_end_pressed)
	result_screen = ColorRect.new()
	result_screen.color = Color(0.05, 0.06, 0.1, 0.88)
	result_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(result_screen)
	_result_title = _make_label(result_screen, 40)
	_result_text = _make_label(result_screen, 18)
	for label: Label in [_result_title, _result_text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	again_button = make_button(result_screen, "Play again", start_battle)
	_result_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_result_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_result_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_screen.add_child(_result_portrait)
	result_screen.add_child(summary)
	add_child(duel)
	add_child(speech)
	add_child(profile)
	help.closed.connect(_on_help_closed)
	add_child(help)
	resized.connect(layout)
	var saved: Battle = _load()
	if saved == null:
		start_battle()
	else:
		_resume(saved)


func start_battle() -> void:
	_begin(GameData.load_battle(MAP_ID, randi()))
	_say("Tap one of your units. Yours are the round ones.")
	_save()
	_busy = true
	_refresh()
	if not await _offer_help() or not await _speak(_pick_speaker("start"), "start"):
		return
	_busy = false
	_refresh()


## Before a new battle, shows how to play to someone who has not seen it yet, and
## waits until they close it. A resumed battle never comes through here.
func _offer_help() -> bool:
	if help_seen:
		return true
	var run: int = _run
	help.open()
	# Closing the card hides it, and so does a restart.
	await help.hidden
	return run == _run


## Pick up a saved battle wherever it stopped, even in the middle of the enemy turn.
func _resume(saved: Battle) -> void:
	_begin(saved)
	_say("Welcome back. Your battle was saved.")
	if battle.outcome() != Battle.Outcome.ONGOING:
		_show_result()
	elif battle.phase == BattleUnit.Team.ENEMIES:
		_run_enemies()
	elif battle.is_phase_done():
		_enemy_phase()


func _begin(new_battle: Battle) -> void:
	_run += 1
	_busy = false
	battle = new_battle
	board.battle = battle
	board.clear_effects()
	said.clear()
	duel.close()
	speech.hide()
	profile.hide()
	help.hide()
	result_screen.hide()
	_select(null)
	layout()
	_refresh()


func is_busy() -> bool:
	return _busy


# --- Taps ---

func _on_tile_tapped(tile: Vector2i) -> void:
	if _busy or battle.outcome() != Battle.Outcome.ONGOING:
		return
	_disarm_buttons()
	var tapped: BattleUnit = battle.unit_at(tile)
	if _selected != null:
		if tapped != null and tapped.team == BattleUnit.Team.ENEMIES:
			_tap_enemy_with_selection(tapped)
			return
		if tapped == null and tile in board.destinations:
			_move_selected(tile)
			return
	if tapped == null:
		_select(null)
		_show_terrain(tile)
	elif battle.can_act(tapped):
		_select(tapped)
		_say(_hint_for(tapped))
	elif tapped.team == BattleUnit.Team.ENEMIES:
		_show_reach(tapped)
	else:
		_select(null)
		_show_unit(tapped)
		_say("%s is done for this turn." % tapped.name)


## Marks where one enemy could move and what else it could attack. Like every
## mark, it goes away with the next _select().
func _show_reach(enemy: BattleUnit) -> void:
	_select(null)
	board.selected = enemy
	var stops: Dictionary[Vector2i, int] = battle.destinations(enemy)
	for tile: Vector2i in stops:
		if tile != enemy.tile:
			board.reach_moves.append(tile)
	for tile: Vector2i in battle.tiles_threatened_by(enemy):
		if not stops.has(tile):
			board.reach_attacks.append(tile)
	_show_unit(enemy)
	_say("Enemy. Squares: it can move there. Crosses: it can also attack there.")


func _tap_enemy_with_selection(enemy: BattleUnit) -> void:
	if enemy not in battle.targets_from(_selected, _selected.tile):
		board.aimed = BoardView.NOWHERE
		_show_unit(enemy)
		_say("Out of range for %s.%s" % [_selected.name, "" if _selected.has_moved else " Move first."])
	elif board.aimed != enemy.tile:
		board.aimed = enemy.tile
		_show_forecast(_selected, enemy)
		_say("Tap %s again to attack with %s." % [enemy.name, _selected.name])
	else:
		_attack(enemy)
	board.queue_redraw()


func _move_selected(tile: Vector2i) -> void:
	var unit: BattleUnit = _selected
	var path: Array[Vector2i] = battle.path_for(unit, tile)
	battle.move_unit(unit, tile)
	_save()
	board.clear_marks()
	_busy = true
	_refresh()
	if await _slide(unit, path):
		_busy = false
		_select(unit)
		_say(_hint_for(unit))


## The student after this one who can still act, in the order the map lists them
## and round again to the same one. Starts from the first if `after` is null.
## Null if no student can act.
static func next_student(in_battle: Battle, after: BattleUnit) -> BattleUnit:
	var start: int = in_battle.units.find(after)
	var count: int = in_battle.units.size()
	for step: int in range(1, count + 1):
		var unit: BattleUnit = in_battle.units[(start + step) % count]
		if unit.team == BattleUnit.Team.STUDENTS and in_battle.can_act(unit):
			return unit
	return null


## Goes through the same code as a tap on that student's tile.
func _on_next_pressed() -> void:
	var unit: BattleUnit = next_student(battle, _selected)
	if unit != null:
		_on_tile_tapped(unit.tile)


func _on_undo_pressed() -> void:
	if _busy or _selected == null or not battle.undo_move(_selected):
		return
	_disarm_buttons()
	_save()
	_select(_selected)
	_say("Move undone. " + _hint_for(_selected))


func _attack(enemy: BattleUnit) -> void:
	var attacker: BattleUnit = _selected
	_select(null)
	_busy = true
	_refresh()
	if await _play_attack(attacker, enemy):
		_busy = false
		_after_action()


func _on_wait_pressed() -> void:
	if _busy or _selected == null:
		return
	_disarm_buttons()
	var unit: BattleUnit = _selected
	battle.wait_unit(unit)
	_save()
	_select(null)
	_say("%s waits." % unit.name)
	_after_action()


func _on_end_pressed() -> void:
	if _busy or battle.outcome() != Battle.Outcome.ONGOING:
		return
	if end_button.text == "End turn":
		_disarm_buttons()
		end_button.text = "Confirm"
		_say("End your turn? Some units can still act.")
		return
	_disarm_buttons()
	_select(null)
	_enemy_phase()


func _on_restart_pressed() -> void:
	if restart_button.text == "Restart":
		_disarm_buttons()
		restart_button.text = "Sure?"
		return
	_disarm_buttons()
	start_battle()


func _on_danger_pressed() -> void:
	_danger_on = not _danger_on
	danger_button.text = "Danger\non" if _danger_on else "Danger"
	_refresh()


func _on_sound_pressed() -> void:
	sounds.toggle_mute()
	sounds.play("move")
	_refresh()


func _on_fights_pressed() -> void:
	quick_fights = not quick_fights
	settings.write("fights", "quick", quick_fights)
	_refresh()


## Only while the game waits for the player, so nothing plays out behind the card.
func _on_help_pressed() -> void:
	if not _busy:
		_disarm_buttons()
		help.open()


func _on_help_closed() -> void:
	help_seen = true
	settings.write("help", "seen", true)


func _disarm_buttons() -> void:
	restart_button.text = "Restart"
	end_button.text = "End turn"


func _on_portrait_pressed() -> void:
	if not _busy and _shown_character != null:
		_disarm_buttons()
		profile.open(_shown_character)


# --- Playing things out. These return false if the battle was restarted meanwhile. ---

func _after_action() -> void:
	if battle.outcome() != Battle.Outcome.ONGOING:
		_show_result()
	elif battle.is_phase_done():
		_enemy_phase()
	else:
		_refresh()


func _enemy_phase() -> void:
	_busy = true
	if await _change_phase("Enemy turn"):
		_run_enemies()


## Every enemy that has not acted yet, then back to the player.
func _run_enemies() -> void:
	_busy = true
	_refresh()
	if not await _pause(0.2):
		return
	for enemy: BattleUnit in battle.living(BattleUnit.Team.ENEMIES):
		if battle.outcome() != Battle.Outcome.ONGOING:
			break
		if not battle.can_act(enemy):
			continue
		if not await _enemy_turn(enemy):
			return
	if battle.outcome() == Battle.Outcome.ONGOING and not await _change_phase("Your turn"):
		return
	_busy = false
	if battle.outcome() != Battle.Outcome.ONGOING:
		_show_result()
		return
	_say("Your turn. Tap one of your units.")
	_refresh()


func _change_phase(announcement: String) -> bool:
	var healed: Dictionary[BattleUnit, int] = battle.end_phase()
	_save()
	_refresh()
	_say(announcement)
	if not await _pause(0.8):
		return false
	for unit: BattleUnit in healed:
		_say("%s recovers %d HP on the fort." % [unit.name, healed[unit]])
		if not await _pause(1.0):
			return false
	return true


func _enemy_turn(enemy: BattleUnit) -> bool:
	var choice: EnemyAI.Choice = EnemyAI.choose(battle, enemy)
	var moves: bool = choice.tile != enemy.tile
	board.selected = enemy
	_show_unit(enemy)
	if choice.target != null:
		_say("%s goes for %s." % [enemy.name, choice.target.name])
	elif moves:
		_say("%s advances." % enemy.name)
	else:
		_say("%s holds position." % enemy.name)
	if moves:
		board.destinations = [choice.tile]
	board.queue_redraw()
	if not await _pause(0.7):
		return false
	# Not saved until the enemy has also acted, so a reload replays its whole turn.
	var path: Array[Vector2i] = battle.path_for(enemy, choice.tile)
	battle.move_unit(enemy, choice.tile)
	board.destinations.clear()
	if not await _slide(enemy, path):
		return false
	if choice.target == null:
		battle.wait_unit(enemy)
		_save()
		if not await _pause(0.4):
			return false
	else:
		board.aimed = choice.target.tile
		_show_forecast(enemy, choice.target)
		board.queue_redraw()
		if not await _pause(1.0) or not await _play_attack(enemy, choice.target):
			return false
	board.clear_marks()
	return true


## The rules settle the whole fight at once; this shows it one blow at a time.
func _play_attack(attacker: BattleUnit, defender: BattleUnit) -> bool:
	board.shown_hp = {attacker: attacker.hp, defender: defender.hp}
	board.selected = attacker
	board.aimed = defender.tile
	_fight_is_quick = quick_fights
	var strikes: Array[Combat.Strike] = battle.attack(attacker, defender)
	_save()
	duel.pace = pace
	if not _fight_is_quick and not await duel.open(attacker, defender, board.shown_hp, battle.grid):
		return false
	for strike: Combat.Strike in strikes:
		var striker: BattleUnit = attacker if strike.by_attacker else defender
		var target: BattleUnit = defender if strike.by_attacker else attacker
		if strike.crit and not await _speak(striker, "crit"):
			return false
		if not await _show_approach(striker, target):
			return false
		board.shown_hp[target] = strike.target_hp_after
		var text: String = "%s misses %s." % [striker.name, target.name]
		if strike.hit:
			text = "%s%s hits %s for %d." % ["Critical! " if strike.crit else "", striker.name, target.name, strike.damage]
		if strike.target_hp_after == 0:
			text += " %s falls!" % target.name
		_say(text)
		_show_unit(target)
		sounds.play("fall" if strike.target_hp_after == 0 else "crit" if strike.crit else "hit" if strike.hit else "miss")
		if not await _show_blow(striker, target, strike) or not await _react(striker, target, strike):
			return false
	if not _fight_is_quick and not await duel.finish():
		return false
	board.clear_effects()
	board.clear_marks()
	return await _pause(0.3)


## The striker goes for its target, in the close-up or on the map.
func _show_approach(striker: BattleUnit, target: BattleUnit) -> bool:
	if not _fight_is_quick:
		return await duel.approach(striker)
	board.selected = striker
	board.aimed = target.tile
	var lunge: Vector2 = _lunge(striker, target)
	return await _animate(0.14, func(t: float) -> void: board.offsets[striker] = lunge * t)


## What the blow did, in the close-up or as words on the map.
func _show_blow(striker: BattleUnit, target: BattleUnit, strike: Combat.Strike) -> bool:
	if not _fight_is_quick:
		return await duel.land(striker, strike)
	var fell: bool = strike.target_hp_after == 0
	board.note = "Miss"
	if strike.hit:
		board.note = "%s-%d" % ["Critical! " if strike.crit else "", strike.damage]
	board.note_color = BoardView.TARGET_MARK if strike.crit else Color.WHITE
	board.note_tile = target.tile
	board.note_below = striker.tile.y < target.tile.y
	board.falling = target if fell else null
	board.falling_size = 1.0
	var lunge: Vector2 = _lunge(striker, target)
	if not await _animate(0.75, func(t: float) -> void:
		board.note_drift = minf(1.0, t * 2.0)
		board.offsets[striker] = lunge * maxf(0.0, 1.0 - t * 4.0)):
		return false
	if fell:
		board.note = "%s falls!" % target.name
		if not await _animate(0.6, func(t: float) -> void: board.falling_size = maxf(0.0, 1.0 - t * 2.0)):
			return false
	board.note = ""
	board.falling = null
	board.queue_redraw()
	return true


## How far a striker leans toward its target on the map, in tiles.
func _lunge(striker: BattleUnit, target: BattleUnit) -> Vector2:
	return Vector2(target.tile - striker.tile).normalized() * 0.3


## What people say about the blow that just landed.
func _react(striker: BattleUnit, target: BattleUnit, strike: Combat.Strike) -> bool:
	if strike.target_hp_after == 0:
		if target.team == BattleUnit.Team.ENEMIES:
			return await _speak(striker, "defeat_enemy")
		if not await _speak(target, "fall"):
			return false
		return await _speak(_pick_speaker("ally_falls"), "ally_falls")
	elif strike.hit and _is_badly_hurt(target):
		return await _speak(target, "hurt")
	return true


func _is_badly_hurt(unit: BattleUnit) -> bool:
	return board.shown_hp.get(unit, unit.hp) * 3 <= unit.max_hp


## A random standing student who has not said this yet, or null.
func _pick_speaker(event: String) -> BattleUnit:
	var able: Array[BattleUnit] = []
	for unit: BattleUnit in battle.living(BattleUnit.Team.STUDENTS):
		var character: Character = characters.get(unit.id)
		if character != null and not character.lines(event).is_empty() and "%s %s" % [unit.id, event] not in said:
			able.append(unit)
	return null if able.is_empty() else able.pick_random()


## Shows a line if this unit has one. Apart from criticals, each student says
## each kind of line once per battle, so talking never slows the game down much.
func _speak(unit: BattleUnit, event: String) -> bool:
	if unit == null:
		return true
	var character: Character = characters.get(unit.id)
	var tag: String = "%s %s" % [unit.id, event]
	if character == null or character.lines(event).is_empty() or (tag in said and event != "crit"):
		return true
	# Someone in a hurry only stops for a fallen student.
	if event in FIGHT_CHATTER and (_fight_is_quick or duel.skipped):
		return true
	said.append(tag)
	if pace <= 0.0:
		return true
	var run: int = _run
	var line: String = character.lines(event).pick_random()
	speech.at_bottom = duel.visible
	speech.open(unit.name, character.portrait(Character.EVENT_MOODS[event]), line)
	var left: float = (1.0 + 0.035 * line.length()) * pace
	while left > 0.0 and not speech.skipped and run == _run:
		await get_tree().process_frame
		left -= get_process_delta_time()
	if run != _run:
		return false
	speech.hide()
	return true


## Slide along the path, one tile at a time.
func _slide(unit: BattleUnit, path: Array[Vector2i]) -> bool:
	var from: Vector2i = unit.moved_from
	for tile: Vector2i in path:
		sounds.play("move")
		var start: Vector2 = Vector2(from - unit.tile)
		var stop: Vector2 = Vector2(tile - unit.tile)
		if not await _animate(0.09, func(t: float) -> void: board.offsets[unit] = start.lerp(stop, t)):
			return false
		from = tile
	board.offsets.erase(unit)
	board.queue_redraw()
	return true


## Calls `step` with 0 to 1 over the given time.
func _animate(seconds: float, step: Callable) -> bool:
	var run: int = _run
	if pace > 0.0:
		var tween: Tween = create_tween()
		tween.tween_method(func(t: float) -> void:
			if run == _run:
				step.call(t)
				board.queue_redraw(), 0.0, 1.0, seconds * pace)
		await tween.finished
	if run != _run:
		return false
	step.call(1.0)
	board.queue_redraw()
	return true


func _pause(seconds: float) -> bool:
	var run: int = _run
	await get_tree().create_timer(seconds * pace).timeout
	return run == _run


# --- Saving ---

func _save() -> void:
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the battle: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(BattleSave.to_data(battle)))
	file.close()


## Null if there is no usable save.
func _load() -> Battle:
	if not FileAccess.file_exists(save_path):
		return null
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path)) != OK or json.data is not Dictionary:
		return null
	return BattleSave.from_data(json.data)


# --- Showing things ---

func _select(unit: BattleUnit) -> void:
	board.clear_marks()
	_selected = unit
	if unit != null:
		board.selected = unit
		if not unit.has_moved:
			for tile: Vector2i in battle.destinations(unit):
				if tile != unit.tile:
					board.destinations.append(tile)
		for target: BattleUnit in battle.targets_from(unit, unit.tile):
			board.targets.append(target.tile)
		_show_unit(unit)
	else:
		_title.text = ""
		_details.text = ""
		_show_portrait(null)
	_refresh()


func _hint_for(unit: BattleUnit) -> String:
	var can_attack: bool = not battle.targets_from(unit, unit.tile).is_empty()
	var where: String = "On %s. " % battle.grid.terrain_at(unit.tile).name.to_lower()
	if unit.has_moved:
		return where + ("Tap a marked enemy to attack, or Wait." if can_attack else "No enemy in range. Tap Wait.")
	return where + ("Tap a blue tile to move or an enemy to attack." if can_attack else "Tap a blue tile to move, or Wait.")


func _show_unit(unit: BattleUnit) -> void:
	_title.text = "%s   %s   HP %d/%d" % [unit.name, GameData.class_name_of(unit.class_id),
		board.shown_hp.get(unit, unit.hp), unit.max_hp]
	_details.text = "Str %d   Mag %d   Skill %d   Speed %d\nDef %d   Res %d   Move %d   Range %s" % [
		unit.strength, unit.magic, unit.skill, unit.speed, unit.defense, unit.resistance, unit.move, range_text(unit.weapon)]
	_show_portrait(characters.get(unit.id), "hurt" if _is_badly_hurt(unit) else "calm")


static func range_text(weapon: Weapon) -> String:
	if weapon.max_range == weapon.min_range:
		return str(weapon.min_range)
	return "%d-%d" % [weapon.min_range, weapon.max_range]


## Puts a portrait beside the info text, or gives the text the full width.
func _show_portrait(character: Character, mood: String = "calm") -> void:
	_shown_character = character
	portrait_button.visible = character != null
	if character != null:
		portrait_button.texture_normal = character.portrait(mood)
	_layout_info()


## Uses the same forecast the real fight is rolled against.
func _show_forecast(attacker: BattleUnit, defender: BattleUnit) -> void:
	var plan: Combat.Forecast = Combat.forecast(attacker, defender, battle.grid, attacker.tile)
	_show_portrait(null)
	_title.text = "%s (HP %d)  vs  %s (HP %d)" % [attacker.name, attacker.hp, defender.name, defender.hp]
	_details.text = "%s\n%s" % [odds_text(attacker, plan.attacker), odds_text(defender, plan.defender)]


## One side of a forecast in words. The help card shows the same.
static func odds_text(unit: BattleUnit, odds: Combat.Odds) -> String:
	if odds.attacks == 0:
		return "%s: cannot strike back" % unit.name
	return "%s: %d damage%s, %d%% hit, %d%% crit" % [
		unit.name, odds.damage, " x%d" % odds.attacks if odds.attacks > 1 else "", odds.hit, odds.crit]


func _show_terrain(tile: Vector2i) -> void:
	var terrain: Terrain = battle.grid.terrain_at(tile)
	var notes: Array[String] = []
	if not terrain.passable:
		notes.append("Cannot be entered")
	if terrain.move_cost > 1:
		notes.append("Costs %d move" % terrain.move_cost)
	if terrain.avoid > 0:
		notes.append("+%d avoid" % terrain.avoid)
	if terrain.defense > 0:
		notes.append("+%d defense" % terrain.defense)
	if terrain.heal_percent > 0:
		notes.append("Heals %d%% each turn" % terrain.heal_percent)
	_show_portrait(null)
	_title.text = terrain.name
	_details.text = ", ".join(notes) if not notes.is_empty() else "No effect"
	_say("")


func _show_result() -> void:
	var won: bool = battle.outcome() == Battle.Outcome.WON
	board.clear_marks()
	sounds.play("win" if won else "lose")
	_result_title.text = "Victory!" if won else "Defeat"
	_result_text.text = "Turn %d. %d of 4 students standing." % [
		battle.turn, battle.living(BattleUnit.Team.STUDENTS).size()] if won else "All of your students have fallen."
	_result_portrait.hide()
	var speaker: BattleUnit = _pick_speaker("win") if won else null
	if speaker != null:
		var character: Character = characters[speaker.id]
		_result_portrait.texture = character.portrait("triumph")
		_result_portrait.show()
		_result_text.text += "\n\"%s\"" % character.lines("win").pick_random()
	summary.show_battle(battle)
	result_screen.show()
	_layout_result()
	_refresh()


func _say(text: String) -> void:
	_message.text = text


func _refresh() -> void:
	var yours: bool = battle.phase == BattleUnit.Team.STUDENTS
	_phase_label.text = "Turn %d\n%s" % [battle.turn, "Your turn" if yours else "Enemy turn"]
	next_button.disabled = _busy or next_student(battle, _selected) == null
	wait_button.disabled = _busy or _selected == null
	end_button.disabled = _busy or not yours
	undo_button.disabled = _busy or _selected == null or not battle.can_undo(_selected)
	help_button.disabled = _busy
	sound_button.text = "Muted" if sounds.muted else "Sound"
	fights_button.text = "Quick\nfights" if quick_fights else "Full\nfights"
	board.danger.clear()
	if _danger_on and yours:
		board.danger = battle.threatened_tiles(BattleUnit.Team.ENEMIES)
	board.queue_redraw()


# --- Layout ---

func _make_label(parent: Control, font_size: int) -> Label:
	var label: Label = Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


## Every button in the game looks like this.
static func make_button(parent: Control, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 17)
	var fills: Dictionary[String, Color] = {"normal": Color("34405e"), "hover": Color("34405e"),
		"pressed": Color("4f6190"), "disabled": Color("222838")}
	for state: String in fills:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = fills[state]
		box.set_corner_radius_all(10)
		button.add_theme_stylebox_override(state, box)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


## The part of the screen clear of the notch and home bar.
func safe_rect() -> Rect2:
	var full: Rect2 = Rect2(Vector2.ZERO, size)
	if test_safe_rect.has_area():
		return test_safe_rect
	var window_size: Vector2 = Vector2(DisplayServer.window_get_size())
	if not OS.has_feature("ios") or window_size.x <= 0.0 or window_size.y <= 0.0:
		return full
	var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	var to_scene: Vector2 = size / window_size
	return Rect2(safe.position * to_scene, safe.size * to_scene).intersection(full)


## Header, map, then the info panel, in one centered column.
func layout() -> void:
	if battle == null:
		return
	var safe: Rect2 = safe_rect()
	var width: float = minf(safe.size.x, COLUMN_WIDTH) - 2.0 * MARGIN
	var left: float = safe.get_center().x - width / 2.0
	var top: float = safe.position.y + MARGIN
	# Each button gets what its words need, then an equal share of what is left.
	var top_buttons: Dictionary[Button, float] = {danger_button: DANGER_WIDTH, fights_button: 44.0,
		sound_button: SOUND_WIDTH, help_button: 44.0, restart_button: RESTART_WIDTH}
	var needed: float = top_buttons.size() * HEADER_GAP
	for button: Button in top_buttons:
		needed += top_buttons[button]
	var extra: float = minf(20.0, (width - PHASE_WIDTH - needed) / top_buttons.size())
	var x: float = left + width - needed - extra * top_buttons.size()
	_place(_phase_label, Rect2(left, top, x - left, 46.0))
	for button: Button in top_buttons:
		x += HEADER_GAP
		_place(button, Rect2(x, top, top_buttons[button] + extra, BUTTON_HEIGHT - 4.0))
		x += top_buttons[button] + extra

	var room: float = safe.end.y - top - HEADER_HEIGHT - PANEL_HEIGHT - MARGIN
	board.tile_size = floorf(minf(width / battle.grid.width, room / battle.grid.height))
	var board_size: Vector2 = Vector2(battle.grid.width, battle.grid.height) * board.tile_size
	_place(board, Rect2(Vector2(safe.get_center().x - board_size.x / 2.0, top + HEADER_HEIGHT), board_size))
	board.queue_redraw()

	_info_area = Rect2(left, board.position.y + board_size.y + MARGIN, width, 112.0)
	_layout_info()
	_place(duel, Rect2(board.position, board_size))
	speech.layout(Rect2(left, board.position.y, width, board_size.y))
	profile.layout(safe, width)
	help.layout(safe, width)
	var button_y: float = safe.end.y - BUTTON_HEIGHT - MARGIN
	var bottom_buttons: Array[Button] = [next_button, undo_button, wait_button, end_button]
	var button_width: float = (width - (bottom_buttons.size() - 1) * MARGIN) / bottom_buttons.size()
	for i: int in bottom_buttons.size():
		_place(bottom_buttons[i], Rect2(left + i * (button_width + MARGIN), button_y, button_width, BUTTON_HEIGHT))

	_layout_result()


## One centered stack: portrait, outcome, summary, Play again. The portrait gives
## up room first, so that the rest always fits.
func _layout_result() -> void:
	var safe: Rect2 = safe_rect()
	var width: float = minf(safe.size.x, COLUMN_WIDTH) - 2.0 * MARGIN
	var left: float = safe.get_center().x - width / 2.0
	_result_text.size.x = width
	var text_height: float = _result_text.get_line_count() * (_result_text.get_line_height() + 3.0)
	var summary_height: float = summary.layout(width)
	# Title, text, summary and button, with the gaps between them.
	var needed: float = 56.0 + text_height + 10.0 + summary_height + 14.0 + 56.0
	var portrait: float = 0.0
	if _result_portrait.visible:
		portrait = clampf(safe.size.y - needed - 2.0 * MARGIN, 0.0, RESULT_PORTRAIT_SIZE)
	var y: float = safe.get_center().y - (needed + portrait) / 2.0
	_place(_result_portrait, Rect2(safe.get_center().x - portrait / 2.0, y, portrait, portrait))
	y += portrait
	_place(_result_title, Rect2(left, y, width, 56.0))
	y += 56.0
	_place(_result_text, Rect2(left, y, width, text_height))
	y += text_height + 10.0
	summary.position = Vector2(left, y)
	y += summary_height + 14.0
	_place(again_button, Rect2(safe.get_center().x - 90.0, y, 180.0, 56.0))


func _layout_info() -> void:
	var indent: float = PORTRAIT_SIZE + 10.0 if portrait_button.visible else 0.0
	var left: float = _info_area.position.x + indent
	var width: float = _info_area.size.x - indent
	var y: float = _info_area.position.y
	_place(portrait_button, Rect2(_info_area.position.x, y + 6.0, PORTRAIT_SIZE, PORTRAIT_SIZE))
	_place(_title, Rect2(left, y, width, 24.0))
	_place(_details, Rect2(left, y + 25.0, width, 42.0))
	_place(_message, Rect2(left, y + 68.0, width, 44.0))


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
