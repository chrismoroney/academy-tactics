extends SceneTree
## Plays whole battles through the real screen using taps only, as a person
## would. scripts/test.sh runs it once per screen shape: -- app, safari or desktop.

const SCREENS: Dictionary[String, Vector2i] = {
	"app": Vector2i(360, 780), "safari": Vector2i(372, 640), "desktop": Vector2i(853, 640)}

## Also writes down which sounds were asked for.
class SoundSpy:
	extends SoundBox
	var heard: Array[String] = []

	func play(sound: String) -> void:
		heard.append(sound)
		super(sound)


## Without a display the window has a fixed size, so the screen gets its own view.
var view: SubViewport = SubViewport.new()
var problems: Array[String] = []
var results: Array[String] = []


func _initialize() -> void:
	_run_all()
	# Never hang: report and stop if something gets stuck.
	await create_timer(45.0).timeout
	print("FAIL screen: gave up after 45 seconds, %d battles finished" % results.size())
	quit(1)


func _run_all() -> void:
	var title: String = OS.get_cmdline_user_args()[0]
	seed(4)
	view.size = SCREENS[title]
	root.add_child(view)
	var screen: BattleScreen = load("res://scenes/battle_screen.tscn").instantiate()
	screen.pace = 0.0
	screen.sounds = SoundSpy.new()
	_use_test_files(screen, title)
	if title == "app":
		screen.test_safe_rect = Rect2(0, 50, 360, 701)
	view.add_child(screen)
	await process_frame
	await process_frame
	screen = await _check_first_help(title, screen)
	_check_layout(title, screen)
	await _check_help(title, screen)
	await _check_controls(title, screen)
	await _check_step_five(title, screen)
	await _check_reach(title, screen)
	await _check_next(title, screen)
	await _check_characters(title, screen)
	await _check_duel(title, screen)
	_check_map_notes(title, screen)
	await _check_quick_fights(title, screen)
	await _check_same_battle(title, screen)
	await _check_summary(title, screen)
	for i: int in 5:
		if not problems.is_empty():
			break
		await _play(title, screen)
		await tap(screen.again_button.get_global_rect().get_center())
		expect(screen.battle.turn == 1 and not screen.result_screen.visible, title + ": Play again starts over")
	await _check_restart_mid_enemy_phase(title, screen)
	await _check_resuming(title, screen)
	print("Screen test, %s: %d battles played by taps (%s), %d problems" % [title, results.size(), ", ".join(results), problems.size()])
	print("%s" % ("screen passed" if problems.is_empty() else "screen FAILED"))
	quit(0 if problems.is_empty() else 1)


func expect(condition: bool, message: String) -> void:
	if not condition and message not in problems:
		problems.append(message)
		print("FAIL screen: " + message)


func tap(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		view.push_input(event, true)
	await process_frame


func tap_tile(screen: BattleScreen, tile: Vector2i) -> void:
	await tap(screen.board.global_position + screen.board.tile_rect(tile).get_center())


func _check_layout(title: String, screen: BattleScreen) -> void:
	var parts: Array[Control] = [screen.restart_button, screen.danger_button, screen.fights_button, screen.sound_button, screen.help_button,
		screen.board, screen.next_button, screen.undo_button, screen.wait_button, screen.end_button]
	for part: Control in parts:
		expect(screen.safe_rect().encloses(part.get_global_rect()), "%s: %s is outside the safe area" % [title, part])
		for other: Control in parts:
			expect(part == other or not part.get_global_rect().intersects(other.get_global_rect()), title + ": parts overlap")
	expect(screen.board.tile_size >= 44.0, "%s: tiles are only %s" % [title, screen.board.tile_size])
	var phase_was: String = screen._phase_label.text
	screen._phase_label.text = "Turn 99\nEnemy turn"
	expect(screen._phase_label.get_line_count() == 2, title + ": the turn text does not fit")
	expect(screen._phase_label.get_global_rect().end.x <= screen.danger_button.get_global_rect().position.x,
		title + ": the turn text runs into the buttons")
	screen._phase_label.text = phase_was
	for button: Button in [screen.restart_button, screen.danger_button, screen.fights_button, screen.sound_button, screen.help_button,
			screen.next_button, screen.undo_button, screen.wait_button, screen.end_button]:
		var was: String = button.text
		for words: String in _labels_of(button, screen):
			button.text = words
			var needed: Vector2 = button.get_minimum_size()
			expect(button.size.x >= needed.x and button.size.y >= needed.y, "%s: %s does not fit its button" % [title, words])
		button.text = was
		expect(button.size.y >= 44.0 and button.size.x >= 44.0, title + ": a button is too small")


## Everything a button can say.
func _labels_of(button: Button, screen: BattleScreen) -> Array[String]:
	if button == screen.end_button:
		return ["End turn", "Confirm"]
	if button == screen.restart_button:
		return ["Restart", "Sure?"]
	if button == screen.danger_button:
		return ["Danger", "Danger\non"]
	if button == screen.sound_button:
		return ["Sound", "Muted"]
	if button == screen.fights_button:
		return ["Full\nfights", "Quick\nfights"]
	return [button.text]


func tap_button(button: Button) -> void:
	await tap(button.get_global_rect().get_center())


## A new player: the card opens before the first battle, and only then.
func _check_first_help(title: String, screen: BattleScreen) -> BattleScreen:
	expect(screen.help.visible and screen.help.current == 0, title + ": a new player sees how to play")
	expect(screen.is_busy() and screen.said.is_empty(), title + ": the battle waits behind the card")
	var start: String = FileAccess.get_file_as_string(screen.save_path)
	expect(start != "", title + ": the new battle is already saved")

	# Closing the game here: the battle is resumed, without the card.
	screen = _reopen(screen)
	await process_frame
	expect(not screen.help.visible and not screen.is_busy(), title + ": the card stays away from a resumed battle")
	expect(FileAccess.get_file_as_string(screen.save_path) == start, title + ": and the battle is the same")

	# It was never closed, so it is still offered before the next new battle.
	screen.start_battle()
	await process_frame
	expect(screen.help.visible, title + ": an unread card comes back before a new battle")
	# Starting over behind it must not leave the older start running.
	screen.start_battle()
	await process_frame
	await process_frame
	expect(screen.help.visible and screen.is_busy() and screen.said.is_empty(), title + ": one card, one new battle")
	start = FileAccess.get_file_as_string(screen.save_path)
	await tap_tile(screen, screen.battle.units[0].tile)
	expect(screen._selected == null and screen.help.visible, title + ": taps do not go through the card")

	# Closing it keeps every other choice in the file.
	screen.settings.write("sound", "muted", false)
	screen.settings.write("fights", "quick", true)
	expect(screen.settings.read("help", "seen", false) == false, title + ": not marked as seen while open")
	await tap_button(screen.help.close_button)
	await process_frame
	await process_frame
	expect(not screen.help.visible and not screen.is_busy(), title + ": Close starts the battle")
	expect(screen.said.size() == 1, title + ": then one student greets it")
	expect(screen.settings.read("help", "seen", false) == true, title + ": it is remembered")
	expect(screen.settings.read("sound", "muted", true) == false and screen.settings.read("fights", "quick", false) == true,
		title + ": and the other settings are kept")
	expect(FileAccess.get_file_as_string(screen.save_path) == start, title + ": the card leaves the saved battle alone")
	screen.settings.write("fights", "quick", false)
	screen.start_battle()
	expect(not screen.help.visible, title + ": it does not open again")
	DirAccess.remove_absolute(screen.save_path)
	screen = _reopen(screen)
	await process_frame
	expect(not screen.help.visible and not screen.is_busy(), title + ": not even after closing the game")
	return screen


## The Help button, the pages, and everything the card must leave alone.
func _check_help(title: String, screen: BattleScreen) -> void:
	var card: HelpCard = screen.help
	var hero: BattleUnit = screen.battle.units[0]
	await tap_tile(screen, hero.tile)
	await tap_tile(screen, Vector2i(2, 5))
	var state: Dictionary = _selection_state(screen)
	var saved: String = FileAccess.get_file_as_string(screen.save_path)
	await tap_button(screen.help_button)
	expect(card.visible and card.current == 0, title + ": Help opens the card")
	expect(card.back_button.disabled and not card.next_button.disabled, title + ": the first page only goes forward")
	expect(card.pages.size() >= 4 and card.pages.size() <= 7, title + ": the card is a few pages")
	for i: int in card.pages.size():
		expect(card.current == i and card.pages[i].is_visible_in_tree(), "%s: help page %d is open" % [title, i + 1])
		_check_help_page(title, screen, card.pages[i])
		await tap_button(card.next_button)
	expect(card.visible and card.current == card.pages.size() - 1 and card.next_button.disabled,
		title + ": Next stops at the last page")
	await tap_button(card.back_button)
	expect(card.current == card.pages.size() - 2, title + ": Back goes back one page")
	await tap_button(card.close_button)
	expect(not card.visible and _selection_state(screen) == state,
		title + ": Close returns to the same selection")
	expect(not screen.undo_button.disabled, title + ": and the move can still be undone")
	expect(FileAccess.get_file_as_string(screen.save_path) == saved, title + ": reading help changes nothing in the battle")
	await tap_button(screen.end_button)
	await tap_button(screen.help_button)
	expect(screen.end_button.text == "End turn", title + ": Help cancels a half-confirmed End turn")
	expect(card.current == 0, title + ": it opens on the first page again")
	await tap_button(card.close_button)
	_check_help_numbers(title, card)

	# Turning the screen, or resizing the browser, while the card is open.
	var was: Vector2i = view.size
	card.open()
	for shape: Vector2i in [Vector2i(800, 640), Vector2i(360, 640), was]:
		view.size = shape
		await process_frame
		for i: int in card.pages.size():
			card.show_page(i)
			_check_help_page("%s, %s" % [title, shape], screen, card.pages[i])
	card.hide()

	# Not while the enemies, a walking student or an opening line are playing out.
	screen.pace = 1.0
	await tap_button(screen.end_button)
	await tap_button(screen.end_button)
	expect(screen.is_busy() and screen.help_button.disabled, title + ": Help is off in the enemy turn")
	await tap_button(screen.help_button)
	expect(not card.visible, title + ": and tapping it then does nothing")
	screen.start_battle()
	expect(screen.help_button.disabled, title + ": Help is off during the opening line")
	screen.pace = 0.0
	screen.start_battle()
	await process_frame
	expect(not screen.help_button.disabled, title + ": Help is on in your turn")


## Everything is whole, readable, inside the safe area and clear of the rest.
func _check_help_page(title: String, screen: BattleScreen, page: HelpCard.Page) -> void:
	var card: HelpCard = screen.help
	var name: String = "%s: help page \"%s\"" % [title, page.title]
	var parts: Array[Control] = [card._progress, card._title, card.back_button, card.close_button, card.next_button]
	for button: Button in [card.back_button, card.close_button, card.next_button]:
		var needed: Vector2 = button.get_minimum_size()
		expect(button.size.x >= maxf(44.0, needed.x) and button.size.y >= maxf(44.0, needed.y), name + ": a button is too small")
	var labels: Array[Label] = [card._progress, card._title]
	var pictures: int = 0
	for block: HelpCard.Block in page.blocks:
		if block.picture != null:
			parts.append(block.picture)
			pictures += 1
			expect(block.picture.mouse_filter == Control.MOUSE_FILTER_IGNORE, name + ": an example takes taps")
			if block.picture is Label:
				labels.append(block.picture)
		if block.label != null:
			parts.append(block.label)
			labels.append(block.label)
	expect(pictures > 0, name + " has no example")
	for label: Label in labels:
		var needed: Vector2 = label.get_minimum_size()
		expect(label.size.x >= needed.x and label.size.y >= needed.y, "%s: \"%s\" is cut off" % [name, label.text])
		expect(label.get_theme_font_size("font_size") >= 15, "%s: \"%s\" is too small" % [name, label.text])
	for part: Control in parts:
		expect(screen.safe_rect().grow(0.1).encloses(part.get_global_rect()), "%s: %s is outside the safe area" % [name, part])
		if part.get_parent() == page:
			expect(card.content_area.grow(0.1).encloses(part.get_global_rect()), "%s: %s does not fit: %s in %s" % [
				name, part, part.get_global_rect(), card.content_area])
		for other: Control in parts:
			expect(part == other or not part.get_global_rect().grow(-0.1).intersects(other.get_global_rect()),
				"%s: %s and %s overlap" % [name, part, other])


## The words match the data, and the examples show what the words say.
func _check_help_numbers(title: String, card: HelpCard) -> void:
	var words: String = ""
	var boards: Dictionary[String, Array] = {}
	for page: HelpCard.Page in card.pages:
		boards[page.title] = []
		for block: HelpCard.Block in page.blocks:
			if block.label != null:
				words += block.label.text + "\n"
			if block.picture is BoardView:
				boards[page.title].append(block.picture)
	for terrain: Terrain in GameData.load_terrain().values():
		var text: String = HelpCard.terrain_text(terrain)
		expect(text == "" or text in words, "%s: help explains %s" % [title, terrain.name])
	expect("at least %d more Speed" % Formulas.DOUBLE_ATTACK_SPEED_LEAD in words, title + ": help has the real Speed lead")
	expect("for %d times the damage" % Formulas.CRIT_MULTIPLIER in words, title + ": help has the real critical damage")
	var fight: Battle = boards["The forecast"][0].battle
	var plan: Combat.Forecast = Combat.forecast(fight.units[0], fight.units[1], fight.grid, fight.units[0].tile)
	expect(BattleScreen.odds_text(fight.units[0], plan.attacker) in words \
		and BattleScreen.odds_text(fight.units[1], plan.defender) in words, title + ": the example forecast is a real one")
	expect(plan.order == ([true, false, true] as Array[bool]), title + ": the example shows striking back and attacking twice")
	expect("3. Maris attacks again" in words and "2. Raider Guard strikes back" in words, title + ": in the real order")
	fight = boards["Striking back"][1].battle
	plan = Combat.forecast(fight.units[0], fight.units[1], fight.grid, fight.units[0].tile)
	expect(plan.attacker.attacks > 0 and plan.defender.attacks == 0, title + ": the distant example cannot strike back")
	expect(not boards["Moving and attacking"][0].destinations.is_empty() \
		and boards["Moving and attacking"][1].targets.size() == 1, title + ": the examples of moving and attacking are marked")
	var danger: BoardView = boards["Danger and Undo"][0]
	expect(not danger.danger.is_empty() and danger.battle.units[1].tile not in danger.danger,
		title + ": the Danger example has striped tiles and a safe student")


func _check_controls(title: String, screen: BattleScreen) -> void:
	var hero: BattleUnit = screen.battle.living(BattleUnit.Team.STUDENTS)[0]
	await tap(screen.restart_button.get_global_rect().get_center())
	await tap_tile(screen, Vector2i(6, 8))
	expect(screen.battle.living(BattleUnit.Team.STUDENTS)[0] == hero, title + ": one tap must not restart")
	expect(screen.restart_button.text == "Restart", title + ": tapping elsewhere cancels the restart")
	await tap(screen.end_button.get_global_rect().get_center())
	expect(screen.battle.phase == BattleUnit.Team.STUDENTS, title + ": one tap must not end the turn")
	await tap_tile(screen, hero.tile)
	var enemy: BattleUnit = screen.battle.living(BattleUnit.Team.ENEMIES)[0]
	await tap_tile(screen, enemy.tile)
	await tap_tile(screen, enemy.tile)
	expect(enemy.hp == enemy.max_hp and not hero.has_acted, title + ": out of range taps do nothing")


func _use_test_files(screen: BattleScreen, title: String) -> void:
	screen.save_path = "user://test_%s.json" % title
	screen.settings.path = "user://test_%s.cfg" % title
	for path: String in [screen.save_path, screen.settings.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _check_step_five(title: String, screen: BattleScreen) -> void:
	screen.start_battle()
	var game: Battle = screen.battle
	var hero: BattleUnit = game.units[0]
	var start: Vector2i = hero.tile
	await tap_tile(screen, start)
	expect(screen.undo_button.disabled, title + ": nothing to undo at first")
	await tap_tile(screen, Vector2i(2, 5))
	await process_frame
	expect(hero.tile == Vector2i(2, 5) and not screen.undo_button.disabled, title + ": undo is offered after moving")
	await tap(screen.undo_button.get_global_rect().get_center())
	expect(hero.tile == start and hero.tile not in screen.board.destinations \
		and not screen.board.destinations.is_empty(), title + ": undo puts the unit back, ready to move")

	expect(screen.board.danger.is_empty(), title + ": the danger zone starts off")
	await tap(screen.danger_button.get_global_rect().get_center())
	expect(screen.board.danger.size() > 10, title + ": the danger zone turns on")
	await tap(screen.danger_button.get_global_rect().get_center())
	expect(screen.board.danger.is_empty(), title + ": and off")

	# Put an enemy next to the hero and compare the words on screen with the rules.
	var foe: BattleUnit = game.living(BattleUnit.Team.ENEMIES)[0]
	foe.tile = Vector2i(1, 7)
	await tap_tile(screen, hero.tile)
	await tap_tile(screen, foe.tile)
	var plan: Combat.Forecast = Combat.forecast(hero, foe, game.grid, hero.tile)
	for odds: Combat.Odds in [plan.attacker, plan.defender]:
		expect("%d damage%s, %d%% hit, %d%% crit" % [odds.damage, " x%d" % odds.attacks if odds.attacks > 1 else "",
			odds.hit, odds.crit] in screen._details.text, title + ": the forecast shows the real numbers")
	expect(foe.hp == foe.max_hp, title + ": looking at the forecast does not attack")

	# Every pairing must fit on its lines.
	for one: BattleUnit in game.units:
		for two: BattleUnit in game.units:
			if one.team != two.team:
				screen._show_forecast(one, two)
				expect(screen._title.get_line_count() == 1 and screen._details.get_line_count() == 2,
					"%s: forecast text too wide: %s | %s" % [title, screen._title.text, screen._details.text])

	var was_muted: bool = screen.sounds.muted
	await tap(screen.sound_button.get_global_rect().get_center())
	expect(screen.sounds.muted != was_muted and screen.sound_button.text == "Muted", title + ": the sound button mutes")
	screen.start_battle()


func _has_reach(screen: BattleScreen) -> bool:
	return not (screen.board.reach_moves.is_empty() and screen.board.reach_attacks.is_empty())


## Tapping one enemy shows what that enemy can do, until the next tap elsewhere.
func _check_reach(title: String, screen: BattleScreen) -> void:
	screen.start_battle()
	await process_frame
	var board: BoardView = screen.board
	var game: Battle = screen.battle
	var team: Array[BattleUnit] = game.living(BattleUnit.Team.STUDENTS)
	var foes: Array[BattleUnit] = game.living(BattleUnit.Team.ENEMIES)
	# A student close to them, so that the crosses also land on someone.
	team[0].tile = Vector2i(3, 4)
	var saved: String = FileAccess.get_file_as_string(screen.save_path)
	for danger_on: bool in [false, true]:
		if danger_on:
			await tap(screen.danger_button.get_global_rect().get_center())
		var danger: Array[Vector2i] = game.threatened_tiles(BattleUnit.Team.ENEMIES)
		var all_attacks: Dictionary[Vector2i, bool] = {}
		for foe: BattleUnit in foes:
			await tap_tile(screen, foe.tile)
			var name: String = "%s: %s, danger %s" % [title, foe.id, "on" if danger_on else "off"]
			expect(board.selected == foe and screen._selected == null, name + ": it is marked but not selected")
			expect(foe.name in screen._title.text, name + ": its numbers are shown")
			expect(screen._message.get_line_count() <= 2, name + ": the explanation fits")
			var moves: Array[Vector2i] = game.destinations(foe).keys()
			moves.erase(foe.tile)
			var attacks: Array[Vector2i] = game.tiles_threatened_by(foe)
			expect(board.reach_moves == moves and not moves.is_empty(), name + ": the squares are where it can move")
			expect(not board.reach_attacks.is_empty(), name + ": there are crosses")
			for tile: Vector2i in board.reach_attacks:
				expect(tile in attacks and tile not in moves and tile != foe.tile, name + ": a cross is a further tile it can attack")
				expect(tile in danger, name + ": and a danger tile")
			for tile: Vector2i in attacks:
				all_attacks[tile] = true
				expect(tile in moves or tile in board.reach_attacks or tile == foe.tile, name + ": no attack is left out")
			expect(board.destinations.is_empty() and board.targets.is_empty(), name + ": no marks of the player's own")
			expect(board.danger == (danger if danger_on else [] as Array[Vector2i]), name + ": the Danger tiles stay as they were")
		expect(all_attacks.size() == danger.size() and all_attacks.has_all(danger), title + ": all enemies together are the Danger tiles")

	# It stays when Danger is switched or the same enemy is tapped again.
	var shown: Array[Vector2i] = board.reach_moves + board.reach_attacks
	await tap(screen.danger_button.get_global_rect().get_center())
	expect(board.danger.is_empty() and board.reach_moves + board.reach_attacks == shown, title + ": Danger off keeps the enemy's tiles")
	await tap_tile(screen, foes.back().tile)
	expect(board.reach_moves + board.reach_attacks == shown, title + ": the same enemy again keeps them")

	# It goes away on a tap anywhere else on the map: ground, a marked tile, a
	# student, or one who is done. Next and a new battle clear it too.
	team[1].has_acted = true
	for tile: Vector2i in [Vector2i(6, 8), board.reach_moves[0], team[2].tile, team[1].tile]:
		screen._select(null)
		await tap_tile(screen, foes[0].tile)
		expect(_has_reach(screen), title + ": an enemy's tiles are shown")
		await tap_tile(screen, tile)
		expect(not _has_reach(screen) and board.selected != foes[0], "%s: a tap on %s clears them" % [title, tile])
	screen._select(null)
	await tap_tile(screen, foes[0].tile)
	await tap(screen.next_button.get_global_rect().get_center())
	expect(not _has_reach(screen) and screen._selected == team[0], title + ": Next clears them")

	# With a student selected, tapping an enemy is about attacking it, as before.
	await tap_tile(screen, foes[0].tile)
	expect(not _has_reach(screen) and screen._selected == team[0] and board.selected == team[0] \
		and not board.destinations.is_empty() and screen._message.text.begins_with("Out of range"),
		title + ": out of range, the student stays selected")
	foes[0].tile = Vector2i(3, 5)
	await tap_tile(screen, team[0].tile)
	await tap_tile(screen, foes[0].tile)
	expect(not _has_reach(screen) and board.aimed == foes[0].tile and "  vs  " in screen._title.text,
		title + ": in range, the forecast opens")
	expect(FileAccess.get_file_as_string(screen.save_path) == saved, title + ": looking at enemies changes nothing in the battle")

	# Ending the turn and restarting.
	screen._select(null)
	await tap_tile(screen, foes[1].tile)
	screen.pace = 1.0
	await tap(screen.end_button.get_global_rect().get_center())
	await tap(screen.end_button.get_global_rect().get_center())
	expect(screen.is_busy() and not _has_reach(screen), title + ": ending the turn clears them")
	await tap_tile(screen, foes[1].tile)
	expect(not _has_reach(screen), title + ": and a tap in the enemy turn shows nothing")
	screen.pace = 0.0
	screen.start_battle()
	await process_frame
	await tap_tile(screen, screen.battle.living(BattleUnit.Team.ENEMIES)[0].tile)
	expect(_has_reach(screen), title + ": it works in a new battle")
	screen.start_battle()
	await process_frame
	expect(not _has_reach(screen), title + ": Restart clears them")


func tap_next(screen: BattleScreen) -> void:
	await tap(screen.next_button.get_global_rect().get_center())


## Everything selecting a student changes on the screen.
func _selection_state(screen: BattleScreen) -> Dictionary:
	var state: Dictionary = {"selected": screen._selected, "marked": screen.board.selected,
		"destinations": screen.board.destinations.duplicate(), "targets": screen.board.targets.duplicate(),
		"reach": screen.board.reach_moves + screen.board.reach_attacks,
		"aimed": screen.board.aimed, "title": screen._title.text, "details": screen._details.text,
		"message": screen._message.text, "character": screen._shown_character,
		"portrait": screen.portrait_button.texture_normal, "portrait shown": screen.portrait_button.visible}
	for button: Button in [screen.restart_button, screen.next_button, screen.undo_button, screen.wait_button, screen.end_button]:
		state[button] = [button.text, button.disabled]
	return state


func _check_next(title: String, screen: BattleScreen) -> void:
	screen.start_battle()
	var game: Battle = screen.battle
	var team: Array[BattleUnit] = game.living(BattleUnit.Team.STUDENTS)
	for i: int in 5:
		await tap_next(screen)
		expect(screen._selected == team[i % 4], title + ": Next goes around in order")

	# The same as a tap, with an enemy aimed at, a student who has moved, and both
	# two-tap buttons armed.
	var foe: BattleUnit = game.living(BattleUnit.Team.ENEMIES)[0]
	foe.tile = Vector2i(1, 7)
	game.move_unit(team[1], Vector2i(4, 6))
	for armed: Button in [screen.restart_button, screen.end_button]:
		for i: int in 4:
			var states: Array[Dictionary] = []
			for use_next: bool in [true, false]:
				screen._select(null)
				await tap_tile(screen, team[i].tile)
				await tap_tile(screen, foe.tile)
				await tap(armed.get_global_rect().get_center())
				var goal: BattleUnit = team[(i + 1) % 4]
				if use_next:
					await tap_next(screen)
				else:
					await tap_tile(screen, goal.tile)
				expect(screen._selected == goal, title + ": Next starts after the selected student")
				states.append(_selection_state(screen))
			expect(states[0] == states[1], title + ": Next does exactly what tapping the student does")
	expect(not team.any(func(unit: BattleUnit) -> bool: return unit.has_acted), title + ": Next uses up nobody's turn")

	# Those who fell or already acted are passed over; the last one left stays selected.
	team[1].hp = 0
	await tap_tile(screen, team[2].tile)
	await tap(screen.wait_button.get_global_rect().get_center())
	await tap_tile(screen, team[0].tile)
	await tap_next(screen)
	expect(screen._selected == team[3], title + ": Next passes over those who cannot act")
	team[0].has_acted = true
	await tap_next(screen)
	expect(screen._selected == team[3] and not screen.next_button.disabled, title + ": Next keeps the only student left")
	team[3].has_acted = true
	screen._select(null)
	expect(screen.next_button.disabled, title + ": Next is off when no student can act")

	# While a student walks, during the enemy turn and during the opening line.
	screen.start_battle()
	await tap_tile(screen, screen.battle.units[0].tile)
	screen.pace = 1.0
	await tap_tile(screen, Vector2i(2, 5))
	expect(screen.is_busy() and screen.next_button.disabled, title + ": Next is off while a student walks")
	await tap_next(screen)
	expect(screen._selected == screen.battle.units[0], title + ": and tapping it then does nothing")
	while screen.is_busy():
		await process_frame
	expect(not screen.next_button.disabled, title + ": Next is back after walking")
	await tap(screen.end_button.get_global_rect().get_center())
	await tap(screen.end_button.get_global_rect().get_center())
	expect(screen.battle.phase == BattleUnit.Team.ENEMIES and screen.next_button.disabled, title + ": Next is off in the enemy turn")
	await tap_next(screen)
	expect(screen._selected == null, title + ": and selects nobody then")
	screen.start_battle()
	expect(screen.is_busy() and screen.next_button.disabled, title + ": Next is off during the opening line")
	screen.pace = 0.0
	screen.start_battle()
	await process_frame
	expect(not screen.next_button.disabled, title + ": Next is on in a new battle")
	for unit: BattleUnit in screen.battle.living(BattleUnit.Team.ENEMIES):
		unit.hp = 0
	screen._show_result()
	expect(screen.next_button.disabled, title + ": Next is off when the battle is over")
	screen.start_battle()


func _check_characters(title: String, screen: BattleScreen) -> void:
	screen.start_battle()
	for unit: BattleUnit in screen.battle.units:
		screen._show_unit(unit)
		expect(screen._title.get_line_count() == 1 and screen._details.get_line_count() == 2,
			"%s: %s info does not fit" % [title, unit.name])
	for unit: BattleUnit in screen.battle.living(BattleUnit.Team.STUDENTS):
		expect(screen.characters.has(unit.id), "%s: %s has no character" % [title, unit.name])
	for id: String in screen.characters:
		var character: Character = screen.characters[id]
		for mood: String in Character.MOODS:
			expect(character.portrait(mood) != null, "%s: %s has no %s portrait" % [title, id, mood])
		for event: String in Character.EVENTS:
			expect(not character.lines(event).is_empty(), "%s: %s has no %s line" % [title, id, event])
			for line: String in character.lines(event):
				screen.speech.open(character.full_name, character.portrait("calm"), line)
				expect(screen.speech.line_fits(), "%s: line too long: %s" % [title, line])
		screen.speech.hide()
		screen.profile.open(character)
		expect(screen.profile.text_fits(), "%s: %s's profile does not fit" % [title, id])
		screen.profile.hide()

	var maris: BattleUnit = screen.battle.units[0]
	screen._select(null)
	await tap_tile(screen, maris.tile)
	screen._say("On forest. Tap a blue tile to move or an enemy to attack.")
	expect(screen._message.get_line_count() <= 2, title + ": the hint does not fit beside the portrait")
	expect(screen.portrait_button.visible, title + ": selecting Maris shows her portrait")
	await tap(screen.portrait_button.get_global_rect().get_center())
	expect(screen.profile.visible, title + ": tapping the portrait opens her page")
	await tap(screen.wait_button.get_global_rect().get_center())
	expect(not screen.profile.visible and not maris.has_acted, title + ": a tap closes the page and nothing else")

	# At real speed the opening line shows, and one tap skips it.
	screen.pace = 5.0
	screen.start_battle()
	await process_frame
	expect(screen.speech.visible and screen.is_busy(), title + ": a student speaks at the start")
	await tap(Vector2(180, 300))
	await process_frame
	await process_frame
	expect(not screen.speech.visible and not screen.is_busy(), title + ": a tap skips the line")
	screen.start_battle()
	await process_frame
	screen.pace = 0.0
	screen.start_battle()
	await process_frame
	await process_frame
	expect(not screen.speech.visible and not screen.is_busy(), title + ": restarting cuts the line off cleanly")
	expect(screen.said.size() == 1 and screen.said[0].ends_with(" start"), title + ": and one student greets the new battle")
	screen.said.clear()
	var speakers: Array[String] = []
	for i: int in 4:
		var speaker: BattleUnit = screen._pick_speaker("ally_falls")
		expect(speaker != null and speaker.id not in speakers, title + ": students take turns speaking")
		if speaker != null:
			speakers.append(speaker.id)
			screen.said.append(speaker.id + " ally_falls")
	expect(screen._pick_speaker("ally_falls") == null, title + ": nobody repeats themselves")
	for id: String in screen.characters:
		for line: String in screen.characters[id].lines("win"):
			screen._result_text.text = "Turn 99. 4 of 4 students standing.\n\"%s\"" % line
			expect(screen._result_text.get_line_count() <= 3, "%s: win line too long: %s" % [title, line])


func _check_duel(title: String, screen: BattleScreen) -> void:
	screen.start_battle()
	for unit: BattleUnit in screen.battle.units:
		for picture: String in ["calm", "hurt", "triumph", "arm"]:
			expect(ResourceLoader.exists("%s/%s.svg" % [DuelView.folder_for(unit), picture]),
				"%s: %s has no %s picture for duels" % [title, unit.name, picture])
		expect(DuelView.MOVES.has(unit.weapon.id), "%s: no duel moves for %s" % [title, unit.weapon.id])
	expect(screen.duel.get_global_rect().is_equal_approx(screen.board.get_global_rect()), title + ": the duel covers the map exactly")

	for skip: bool in [true, false]:
		screen.pace = 0.0
		screen.start_battle()
		var maris: BattleUnit = screen.battle.units[0]
		var guard: BattleUnit = screen.battle.units.filter(func(u: BattleUnit) -> bool: return u.id == "raider_lance")[0]
		maris.tile = guard.tile + Vector2i(0, 1)
		screen._select(maris)
		screen.pace = 1.0
		screen._attack(guard)
		await process_frame
		expect(screen.duel.visible and screen.is_busy(), title + ": attacking opens the duel")
		expect(screen.next_button.disabled, title + ": Next is off during a duel")
		expect(roundi(screen.duel._fighter(guard).hp) == guard.max_hp, title + ": the duel starts from the HP before the fight")
		if skip:
			await tap(screen.duel.get_global_rect().get_center())
			await create_timer(0.6).timeout
			expect(not screen.duel.visible and not screen.is_busy() and maris.has_acted, title + ": a tap skips the duel")
			expect(screen.board.shown_hp.is_empty(), title + ": the map shows real HP after a duel")
		else:
			await tap(screen.restart_button.get_global_rect().get_center())
			await tap(screen.restart_button.get_global_rect().get_center())
			expect(not screen.duel.visible and screen.battle.turn == 1, title + ": Restart works during a duel")
	screen.pace = 0.0
	screen.start_battle()
	await process_frame


func tap_fights(screen: BattleScreen) -> void:
	await tap(screen.fights_button.get_global_rect().get_center())


## The words shown on the map stay whole and on it, wherever the fight is.
func _check_map_notes(title: String, screen: BattleScreen) -> void:
	var board: BoardView = screen.board
	var notes: Array[String] = ["Miss", "-0", "Critical! -99"]
	for unit: BattleUnit in screen.battle.units:
		notes.append("%s falls!" % unit.name)
	expect(board.note_font_size() >= 20, title + ": words on the map are too small")
	for words: String in notes:
		board.note = words
		for y: int in screen.battle.grid.height:
			for x: int in screen.battle.grid.width:
				for below: bool in [true, false]:
					board.note_tile = Vector2i(x, y)
					board.note_below = below
					board.note_drift = 1.0
					expect(Rect2(Vector2.ZERO, board.size).grow(0.1).encloses(board.note_rect()),
						"%s: \"%s\" leaves the map" % [title, words])
	board.clear_effects()
	expect(board.note == "", title + ": no words are left on the map")


## A new battle where Maris, nearly fallen, stands below a raider.
func _set_up_fight(screen: BattleScreen, battle_seed: int) -> Array[BattleUnit]:
	screen._begin(GameData.load_battle(BattleScreen.MAP_ID, battle_seed))
	var maris: BattleUnit = screen.battle.units[0]
	var guard: BattleUnit = screen.battle.units.filter(func(u: BattleUnit) -> bool: return u.id == "raider_lance")[0]
	maris.tile = guard.tile + Vector2i(0, 1)
	maris.hp = 1
	return [maris, guard]


func _kind_of(strike: Combat.Strike) -> String:
	return "fall" if strike.target_hp_after == 0 else "crit" if strike.crit else "hit" if strike.hit else "miss"


func _check_quick_fights(title: String, screen: BattleScreen) -> void:
	var spy: SoundSpy = screen.sounds
	expect(not screen.quick_fights and screen.fights_button.text == "Full\nfights", title + ": full fights are the default")
	var was_muted: bool = spy.muted
	await tap_fights(screen)
	expect(screen.quick_fights and screen.fights_button.text == "Quick\nfights", title + ": the button chooses quick fights")
	expect(screen.settings.read("sound", "muted", false) == was_muted, title + ": choosing fights keeps the sound setting")
	await tap(screen.sound_button.get_global_rect().get_center())
	await tap(screen.sound_button.get_global_rect().get_center())
	expect(screen.settings.read("fights", "quick", false) == true, title + ": the sound button keeps the fights setting")
	expect(spy.muted == was_muted, title + ": and still works")

	# Find fights that between them show every kind of blow, and watch those.
	var unseen: Array[String] = ["hit", "miss", "crit", "fall"]
	for battle_seed: int in range(1, 400):
		if unseen.is_empty():
			break
		for maris_attacks: bool in [true, false]:
			var pair: Array[BattleUnit] = _set_up_fight(screen, battle_seed)
			if not maris_attacks:
				pair.reverse()
			var before: Dictionary = BattleSave.to_data(screen.battle)
			var strikes: Array[Combat.Strike] = screen.battle.attack(pair[0], pair[1])
			var kinds: Array = strikes.map(_kind_of)
			if not kinds.any(func(kind: String) -> bool: return kind in unseen):
				continue
			unseen = unseen.filter(func(kind: String) -> bool: return kind not in kinds)
			var after: Dictionary = BattleSave.to_data(screen.battle)
			screen._begin(BattleSave.from_data(JSON.parse_string(JSON.stringify(before))))
			var ids: Array = pair.map(func(u: BattleUnit) -> String: return u.id)
			var again: Array = ids.map(func(id: String) -> BattleUnit:
				return screen.battle.units.filter(func(u: BattleUnit) -> bool: return u.id == id)[0])
			await _watch_quick_fight(title, screen, again[0], again[1], strikes)
			expect(BattleSave.to_data(screen.battle) == after, title + ": a quick fight ends as the rules decided")
	expect(unseen.is_empty(), "%s: no fight showed %s" % [title, unseen])

	# Restarting in the middle leaves nothing behind.
	var fighters: Array[BattleUnit] = _set_up_fight(screen, 1)
	screen.pace = 1.0
	screen._select(fighters[0])
	screen._attack(fighters[1])
	await create_timer(0.3).timeout
	expect(screen.board.note != "" and not screen.duel.visible, title + ": a quick fight is under way on the map")
	screen.pace = 0.0
	await tap(screen.restart_button.get_global_rect().get_center())
	await tap(screen.restart_button.get_global_rect().get_center())
	await create_timer(0.3).timeout
	expect(screen.board.note == "" and screen.board.falling == null and screen.board.offsets.is_empty() \
		and not screen.is_busy(), title + ": Restart works during a quick fight")

	# Changing the setting during a fight counts from the next one.
	fighters = _set_up_fight(screen, 1)
	screen.pace = 0.1
	screen._select(fighters[0])
	screen._attack(fighters[1])
	await tap_fights(screen)
	while screen.battle.phase == BattleUnit.Team.STUDENTS and screen.is_busy():
		expect(not screen.duel.visible, title + ": a fight that began quick stays quick")
		await process_frame
	expect(not screen.quick_fights, title + ": the button goes back to full fights")
	screen.pace = 0.0
	screen.start_battle()
	await process_frame


## Plays one fight at speed and compares everything shown with the real blows.
func _watch_quick_fight(title: String, screen: BattleScreen, attacker: BattleUnit, defender: BattleUnit,
		strikes: Array[Combat.Strike]) -> void:
	var notes: Array[String] = []
	var messages: Array[String] = []
	var sounds: Array[String] = []
	var student_falls: bool = false
	for strike: Combat.Strike in strikes:
		var striker: BattleUnit = attacker if strike.by_attacker else defender
		var target: BattleUnit = defender if strike.by_attacker else attacker
		notes.append("Miss" if not strike.hit else ("Critical! -%d" if strike.crit else "-%d") % strike.damage)
		messages.append("%s>%s" % [striker.name, target.name])
		sounds.append(_kind_of(strike))
		if strike.target_hp_after == 0:
			notes.append("%s falls!" % target.name)
			messages.append(messages.back())
			student_falls = target.team == BattleUnit.Team.STUDENTS
	var spy: SoundSpy = screen.sounds
	spy.heard.clear()
	screen.said.clear()
	screen.pace = 0.25
	var ended: Array[bool] = []
	var fight: Callable = func() -> void: ended.append(await screen._play_attack(attacker, defender))
	fight.call()
	var seen: Array[String] = []
	var seen_messages: Array[String] = []
	var spoke: bool = false
	var was: String = ""
	while ended.is_empty():
		expect(not screen.duel.visible, title + ": quick fights never open the close-up")
		spoke = spoke or screen.speech.visible
		var note: String = screen.board.note
		if note != was and note != "":
			seen.append(note)
			var target: BattleUnit = screen.battle.units.filter(func(u: BattleUnit) -> bool: return u.tile == screen.board.note_tile)[0]
			seen_messages.append("%s>%s" % [screen.board.selected.name, target.name])
			expect(screen._message.text.begins_with(screen.board.selected.name) \
				or screen._message.text.begins_with("Critical! " + screen.board.selected.name), title + ": the message names who struck")
			expect(screen._message.get_line_count() <= 2, title + ": the message fits")
		was = note
		await process_frame
	screen.pace = 0.0
	expect(seen == notes, "%s: the map showed %s, not %s" % [title, seen, notes])
	expect(seen_messages == messages, "%s: the marks showed %s, not %s" % [title, seen_messages, messages])
	expect(spy.heard == sounds, "%s: heard %s, not %s" % [title, spy.heard, sounds])
	expect(spoke == student_falls, title + ": students speak in a quick fight only when one of them falls")
	expect(student_falls == ("maris fall" in screen.said), title + ": the fallen student has the last word")
	expect(screen.said.all(func(tag: String) -> bool: return tag.ends_with("fall") or tag.ends_with("ally_falls")),
		title + ": quick fights leave out other lines")
	expect(screen.board.shown_hp.is_empty() and screen.board.offsets.is_empty(), title + ": the map is back to normal")


func _students(screen: BattleScreen) -> Array[BattleUnit]:
	return screen.battle.units.filter(func(u: BattleUnit) -> bool: return u.team == BattleUnit.Team.STUDENTS)


## The table says what the rules counted, and names the standout they chose.
func _check_summary_numbers(title: String, screen: BattleScreen) -> void:
	var record: BattleRecord = screen.battle.record
	var students: Array[BattleUnit] = _students(screen)
	expect(screen.summary.is_visible_in_tree() and screen.summary.rows.size() == students.size() + 1,
		title + ": the summary has a line for each student")
	for i: int in students.size():
		var counts: BattleRecord.Tally = record.tally(students[i])
		var shown: Array = screen.summary.rows[i + 1].map(func(cell: Label) -> String: return cell.text)
		var real: Array = [students[i].name, str(counts.dealt), str(counts.defeated), str(counts.taken),
			"Standing" if students[i].is_alive() else "Fell"]
		expect(shown == real, "%s: the summary shows %s, not %s" % [title, shown, real])
	var best: BattleUnit = record.standout(students)
	expect(screen.summary.standout_label.visible == (best != null), title + ": a standout is named if there is one")
	expect(best == null or screen.summary.standout_label.text == "Standout: " + best.name, title + ": the right standout")
	expect(screen.summary.note_label.visible != record.complete, title + ": the note shows only if fights are missing")


## Every part is whole, inside the safe area and clear of the others.
func _check_result_fits(title: String, screen: BattleScreen) -> void:
	var parts: Array[Control] = [screen._result_title, screen._result_text, screen.summary, screen.again_button]
	if screen._result_portrait.visible:
		parts.append(screen._result_portrait)
		expect(screen._result_portrait.size.x >= 64.0, title + ": the portrait is too small")
	for part: Control in parts:
		expect(screen.safe_rect().encloses(part.get_global_rect()), "%s: %s is outside the safe area" % [title, part])
		for other: Control in parts:
			expect(part == other or not part.get_global_rect().grow(-0.1).intersects(other.get_global_rect()),
				"%s: %s and %s overlap" % [title, part, other])
	var words: Array[Label] = [screen.summary.standout_label, screen.summary.note_label]
	for row: Array in screen.summary.rows:
		words.append_array(row)
	for label: Label in words:
		if not label.visible:
			continue
		var needed: Vector2 = label.get_minimum_size()
		var line_height: float = label.get_line_height() * label.get_line_count()
		expect(label.size.x >= needed.x and label.size.y >= line_height, "%s: \"%s\" does not fit" % [title, label.text])
		expect(label.get_theme_font_size("font_size") >= 14, title + ": the summary is too small to read")
		expect(screen.summary.get_global_rect().grow(0.1).encloses(label.get_global_rect()),
			"%s: \"%s\" leaves the summary: %s, %s" % [title, label.text, label.get_global_rect(), screen.summary.get_global_rect()])
		for other: Label in words:
			expect(label == other or not other.visible \
				or not label.get_global_rect().grow(-0.1).intersects(other.get_global_rect()),
				"%s: \"%s\" and \"%s\" overlap" % [title, label.text, other.text])
	expect(screen.again_button.size.y >= 44.0 and screen.again_button.size.x >= 44.0, title + ": Play again is too small")


## The result screen at its fullest, after a win and after a defeat.
func _check_summary(title: String, screen: BattleScreen) -> void:
	for won: bool in [true, false]:
		for complete: bool in [true, false]:
			var name: String = "%s, %s, %s" % [title, "win" if won else "defeat", "complete" if complete else "incomplete"]
			screen.start_battle()
			await process_frame
			screen.battle.turn = 99
			screen.battle.record.complete = complete
			for unit: BattleUnit in screen.battle.units:
				var counts: BattleRecord.Tally = screen.battle.record.tally(unit)
				counts.dealt = 888
				counts.defeated = 5
				counts.taken = 888
				if (unit.team == BattleUnit.Team.ENEMIES) == won:
					unit.hp = 0
			screen._show_result()
			_check_summary_numbers(name, screen)
			expect(screen._result_portrait.visible == won, name + ": the portrait shows after a win")
			await process_frame
			_check_result_fits(name, screen)
			if won:
				for id: String in screen.characters:
					for line: String in screen.characters[id].lines("win"):
						screen._result_text.text = "Turn 99. 4 of 4 students standing.\n\"%s\"" % line
						screen.layout()
						_check_result_fits(name, screen)
			await tap(screen.again_button.get_global_rect().get_center())
			expect(screen.battle.turn == 1 and not screen.result_screen.visible, name + ": Play again works")
			expect(screen.battle.record.complete and screen.battle.record.standout(screen.battle.units) == null,
				name + ": a new battle counts from zero")


## Closing the game in the middle keeps the counts; an older save starts them at
## zero and says so on the result screen.
func _check_counts_survive(title: String, screen: BattleScreen) -> BattleScreen:
	for old_save: bool in [false, true]:
		var pair: Array[BattleUnit] = _set_up_fight(screen, 1)
		pair[0].hp = pair[0].max_hp
		screen._select(pair[0])
		await screen._play_attack(pair[0], pair[1])
		var before: Dictionary = BattleSave.to_data(screen.battle)
		var fought: BattleRecord.Tally = screen.battle.record.tally(pair[0])
		expect(fought.dealt + fought.taken > 0, title + ": the fight was counted")
		if old_save:
			before["version"] = 1
			before.erase("counts_complete")
			for unit: Dictionary in before["units"]:
				for count: String in ["dealt", "defeated", "taken"]:
					unit.erase(count)
			var file: FileAccess = FileAccess.open(screen.save_path, FileAccess.WRITE)
			file.store_string(JSON.stringify(before))
			file.close()
		screen = _reopen(screen)
		await process_frame
		if old_save:
			expect(screen.battle.units[0].tile == pair[0].tile and screen.battle.units[0].hp == pair[0].hp,
				title + ": an older save still opens")
			expect(not screen.battle.record.complete and screen.battle.record.standout(screen.battle.units) == null,
				title + ": its counts start from zero")
		else:
			expect(BattleSave.to_data(screen.battle) == before, title + ": the counts survive closing the game")
		for unit: BattleUnit in screen.battle.living(BattleUnit.Team.ENEMIES):
			unit.hp = 0
		screen._save()
		screen = _reopen(screen)
		await process_frame
		expect(screen.result_screen.visible and screen.summary.note_label.visible == old_save,
			title + ": only an older save is marked incomplete")
		_check_summary_numbers(title, screen)
		_check_result_fits(title, screen)
	return screen


## The same battle played both ways must match at every step, dice and sounds too.
func _check_same_battle(title: String, screen: BattleScreen) -> void:
	var spy: SoundSpy = screen.sounds
	for battle_seed: int in [11, 12]:
		var played: Array = []
		for quick: bool in [false, true]:
			if screen.quick_fights != quick:
				await tap_fights(screen)
			screen._begin(GameData.load_battle(BattleScreen.MAP_ID, battle_seed))
			spy.heard.clear()
			var saves: Array[String] = await _play(title, screen)
			played.append([saves, spy.heard.duplicate()])
		expect(played[0][0].size() > 5 and played[0][0] == played[1][0], title + ": full and quick fights give the same battle")
		expect(played[0][1] == played[1][1], title + ": full and quick fights make the same sounds")
	await tap_fights(screen)
	expect(not screen.quick_fights, title + ": back to full fights")
	screen.start_battle()
	await process_frame


## Closing the game at any moment and opening it again.
func _check_resuming(title: String, screen: BattleScreen) -> void:
	await tap_fights(screen)
	screen.pace = 0.02
	for moment: int in 12:
		screen.start_battle()
		while screen.is_busy():
			await process_frame
		var hero: BattleUnit = screen.battle.units[0]
		await tap_tile(screen, hero.tile)
		await tap_tile(screen, Vector2i(2, 4))
		while screen.is_busy():
			await process_frame
		await tap(screen.end_button.get_global_rect().get_center())
		await tap(screen.end_button.get_global_rect().get_center())
		await create_timer(moment * 0.02).timeout
		var on_disk: Variant = JSON.parse_string(FileAccess.get_file_as_string(screen.save_path))
		var again: BattleScreen = _reopen(screen)
		await process_frame
		expect(on_disk is Dictionary and again.battle.turn >= int(on_disk["turn"]), title + ": the battle comes back")
		expect(again.sounds.muted, title + ": mute is remembered")
		expect(again.quick_fights and again.fights_button.text == "Quick\nfights", title + ": quick fights are remembered")
		var frames: int = 0
		while again.is_busy() and frames < 3000:
			frames += 1
			await process_frame
		var over: bool = again.battle.outcome() != Battle.Outcome.ONGOING
		expect(over or (again.battle.turn == 2 and again.battle.phase == BattleUnit.Team.STUDENTS),
			title + ": the enemy turn finishes after reopening")
		screen = again
	screen.pace = 0.0
	screen.start_battle()
	for unit: BattleUnit in screen.battle.living(BattleUnit.Team.ENEMIES):
		unit.hp = 0
	screen._save()
	screen = _reopen(screen)
	expect(screen.result_screen.visible, title + ": a finished battle reopens on its result")
	screen = await _check_counts_survive(title, screen)
	for rubbish: String in ["", "{", "[1]", "null", "{\"version\": 1}"]:
		var file: FileAccess = FileAccess.open(screen.save_path, FileAccess.WRITE)
		file.store_string(rubbish)
		file.close()
		screen = _reopen(screen)
		expect(screen.battle.turn == 1 and screen.battle.units.size() == 9, title + ": a damaged save starts a new battle")
	_use_test_files(screen, title)


func _reopen(old: BattleScreen) -> BattleScreen:
	var fresh: BattleScreen = load("res://scenes/battle_screen.tscn").instantiate()
	fresh.pace = old.pace
	fresh.sounds.free()
	fresh.sounds = SoundSpy.new()
	fresh.save_path = old.save_path
	fresh.settings.path = old.settings.path
	fresh.test_safe_rect = old.test_safe_rect
	old.free()
	view.add_child(fresh)
	return fresh


## Plays to the end and returns what was on disk after each of the player's actions.
func _play(title: String, screen: BattleScreen) -> Array[String]:
	var saves: Array[String] = []
	var guard: int = 0
	while screen.battle.outcome() == Battle.Outcome.ONGOING and guard < 2000:
		guard += 1
		if screen.is_busy():
			await process_frame
			continue
		var game: Battle = screen.battle
		var ready_units: Array[BattleUnit] = game.living(BattleUnit.Team.STUDENTS).filter(game.can_act)
		if ready_units.is_empty():
			await process_frame
			continue
		var hero: BattleUnit = ready_units[0]
		var choice: EnemyAI.Choice = EnemyAI.choose(game, hero)
		# Reach students both ways; with nobody selected, Next starts from the first.
		if guard % 2 == 0:
			await tap_next(screen)
		else:
			await tap_tile(screen, hero.tile)
		expect(screen._selected == hero, title + ": the student is selected")
		if choice.tile != hero.tile:
			await tap_tile(screen, choice.tile)
			while screen.is_busy():
				await process_frame
			expect(hero.tile == choice.tile, title + ": tapping a tile moves the unit")
		if choice.target != null:
			await tap_tile(screen, choice.target.tile)
			expect(not hero.has_acted, title + ": the first tap on a target must not attack")
			await tap_tile(screen, choice.target.tile)
		else:
			await tap(screen.wait_button.get_global_rect().get_center())
		expect(hero.has_acted, title + ": the unit finished its action")
		saves.append(FileAccess.get_file_as_string(screen.save_path))
	while screen.is_busy():
		await process_frame
	await process_frame
	expect(guard < 2000, title + ": the battle never ended")
	expect(screen.result_screen.visible, title + ": the result screen appears")
	_check_summary_numbers(title, screen)
	results.append("won" if screen.battle.outcome() == Battle.Outcome.WON else "lost")
	saves.append(FileAccess.get_file_as_string(screen.save_path))
	return saves


func _check_restart_mid_enemy_phase(title: String, screen: BattleScreen) -> void:
	screen.pace = 0.05
	await tap(screen.end_button.get_global_rect().get_center())
	await tap(screen.end_button.get_global_rect().get_center())
	expect(screen.is_busy(), title + ": End turn twice starts the enemy turn")
	await tap(screen.restart_button.get_global_rect().get_center())
	await tap(screen.restart_button.get_global_rect().get_center())
	var fresh: Battle = screen.battle
	await create_timer(0.5).timeout
	expect(screen.battle == fresh and fresh.turn == 1 and fresh.phase == BattleUnit.Team.STUDENTS \
		and not screen.is_busy(), title + ": restarting during the enemy turn is clean")
	for fighter: BattleUnit in fresh.units:
		expect(not fighter.has_moved and fighter.hp == fighter.max_hp, title + ": nothing leaks into the new battle")
