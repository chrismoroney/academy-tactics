extends SceneTree
## Plays whole battles through the real screen using taps only, as a person
## would. scripts/test.sh runs it once per screen shape: -- app, safari or desktop.

const SCREENS: Dictionary[String, Vector2i] = {
	"app": Vector2i(360, 780), "safari": Vector2i(372, 640), "desktop": Vector2i(853, 640)}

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
	if title == "app":
		screen.test_safe_rect = Rect2(0, 50, 360, 701)
	view.add_child(screen)
	await process_frame
	await process_frame
	_check_layout(title, screen)
	await _check_controls(title, screen)
	for i: int in 5:
		if not problems.is_empty():
			break
		await _play(title, screen)
		await tap(screen.again_button.get_global_rect().get_center())
		expect(screen.battle.turn == 1 and not screen.result_screen.visible, title + ": Play again starts over")
	await _check_restart_mid_enemy_phase(title, screen)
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
	var parts: Array[Control] = [screen.restart_button, screen.board, screen.wait_button, screen.end_button]
	for part: Control in parts:
		expect(screen.safe_rect().encloses(part.get_global_rect()), "%s: %s is outside the safe area" % [title, part])
		for other: Control in parts:
			expect(part == other or not part.get_global_rect().intersects(other.get_global_rect()), title + ": parts overlap")
	expect(screen.board.tile_size >= 44.0, "%s: tiles are only %s" % [title, screen.board.tile_size])
	for button: Button in [screen.restart_button, screen.wait_button, screen.end_button]:
		expect(button.size.y >= 44.0 and button.size.x >= 44.0, title + ": a button is too small")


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


func _play(title: String, screen: BattleScreen) -> void:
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
		await tap_tile(screen, hero.tile)
		if choice.tile != hero.tile:
			await tap_tile(screen, choice.tile)
			expect(hero.tile == choice.tile, title + ": tapping a tile moves the unit")
		if choice.target != null:
			await tap_tile(screen, choice.target.tile)
			expect(not hero.has_acted, title + ": the first tap on a target must not attack")
			await tap_tile(screen, choice.target.tile)
		else:
			await tap(screen.wait_button.get_global_rect().get_center())
		expect(hero.has_acted, title + ": the unit finished its action")
	while screen.is_busy():
		await process_frame
	await process_frame
	expect(guard < 2000, title + ": the battle never ended")
	expect(screen.result_screen.visible, title + ": the result screen appears")
	results.append("won" if screen.battle.outcome() == Battle.Outcome.WON else "lost")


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
