extends TestCase

const S: BattleUnit.Team = BattleUnit.Team.STUDENTS
const E: BattleUnit.Team = BattleUnit.Team.ENEMIES


func test_undo_until_the_unit_acts() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0))
	var game: Battle = battle([".....", "....."], [student, unit(E, Vector2i(4, 0))])
	check(not game.undo_move(student), "nothing to undo yet")
	game.move_unit(student, Vector2i(2, 0))
	check(game.undo_move(student), "undo the move")
	equal(student.tile, Vector2i(0, 0), "back where it started")
	check(game.move_unit(student, Vector2i(1, 0)), "can move again after undoing")
	game.wait_unit(student)
	check(not game.undo_move(student), "too late after acting")
	equal(student.tile, Vector2i(1, 0), "and it stays put")


func test_no_undo_onto_someone_else() -> void:
	var first: BattleUnit = unit(S, Vector2i(0, 0))
	var second: BattleUnit = unit(S, Vector2i(0, 1))
	var game: Battle = battle(["....", "...."], [first, second, unit(E, Vector2i(3, 1))])
	game.move_unit(first, Vector2i(1, 0))
	game.move_unit(second, Vector2i(0, 0))
	check(not game.undo_move(first), "the old tile is taken")
	check(game.undo_move(second), "undo the second one first")
	check(game.undo_move(first), "then the first works")


func test_path_is_walkable_and_as_cheap_as_promised() -> void:
	var game: Battle = GameData.load_battle("first_battle", 1)
	for fighter: BattleUnit in game.units:
		var costs: Dictionary[Vector2i, int] = game.destinations(fighter)
		for goal: Vector2i in costs:
			var at: Vector2i = fighter.tile
			var spent: int = 0
			for tile: Vector2i in game.path_for(fighter, goal):
				check(BattleGrid.distance(at, tile) == 1, "one step at a time")
				spent += game.grid.terrain_at(tile).move_cost
				at = tile
			check(at == goal and spent == costs[goal], "%s to %s" % [fighter.id, goal])


func test_danger_zone_shape() -> void:
	var archer: BattleUnit = unit(E, Vector2i(0, 0), {"weapon": weapon(2, 2), "move": 0})
	var game: Battle = battle(["..#", "..."], [archer, unit(S, Vector2i(2, 1))])
	equal(game.threatened_tiles(E), [Vector2i(1, 1)] as Array[Vector2i], "range 2 only, and never a wall")
	archer.hp = 0
	equal(game.threatened_tiles(E).size(), 0, "the fallen threaten nothing")
	equal(game.tiles_threatened_by(archer).size(), 0, "nor does one fallen unit alone")


func test_one_unit_threatens_only_its_own_tiles() -> void:
	var near: BattleUnit = unit(E, Vector2i(0, 0), {"move": 1})
	var far: BattleUnit = unit(E, Vector2i(6, 0), {"move": 0})
	var game: Battle = battle(["......."], [near, far, unit(S, Vector2i(3, 0))])
	var tiles: Array[Vector2i] = game.tiles_threatened_by(near)
	tiles.sort()
	equal(tiles, [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i], "one step, then one tile further")
	equal(game.tiles_threatened_by(far), [Vector2i(5, 0)] as Array[Vector2i], "the other one's are separate")


func test_single_enemies_add_up_to_exactly_the_danger_zone() -> void:
	var compared: int = 0
	for battle_seed: int in 25:
		var game: Battle = GameData.load_battle("first_battle", battle_seed)
		for i: int in 400:
			for team: BattleUnit.Team in [E, S]:
				var together: Dictionary[Vector2i, bool] = {}
				for fighter: BattleUnit in game.living(team):
					for tile: Vector2i in game.tiles_threatened_by(fighter):
						together[tile] = true
				var added_up: Array[Vector2i] = together.keys()
				var danger: Array[Vector2i] = game.threatened_tiles(team)
				added_up.sort()
				danger.sort()
				check(added_up == danger, "seed %d, step %d: one by one they differ from the danger zone" % [battle_seed, i])
				compared += 1
			if game.outcome() != Battle.Outcome.ONGOING:
				break
			_step(game)
	check(compared > 1000, "enough positions were compared, got %d" % compared)


func test_every_real_enemy_attack_was_in_the_danger_zone() -> void:
	var attacks: int = 0
	for battle_seed: int in 25:
		var game: Battle = GameData.load_battle("first_battle", battle_seed)
		while game.outcome() == Battle.Outcome.ONGOING and game.turn < 60:
			var danger: Array[Vector2i] = game.threatened_tiles(E)
			var students: int = game.living(S).size()
			for fighter: BattleUnit in game.living(game.phase):
				if not game.can_act(fighter):
					continue
				var choice: EnemyAI.Choice = EnemyAI.choose(game, fighter)
				# When a student falls it stops blocking the way, so skip those turns.
				if game.phase == E and choice.target != null and game.living(S).size() == students:
					attacks += 1
					check(choice.target.tile in danger, "attack on a tile marked safe")
				_act(game, fighter, choice)
			game.end_phase()
	check(attacks > 100, "enough attacks were checked, got %d" % attacks)


func test_a_restored_battle_plays_out_identically() -> void:
	for battle_seed: int in 10:
		var original: Battle = GameData.load_battle("first_battle", battle_seed * 7919 + 9007199254740993)
		for i: int in 11:
			_step(original)
		var copy: Battle = _through_json(original)
		check(copy != null, "it loads")
		for i: int in 200:
			equal(BattleSave.to_data(copy), BattleSave.to_data(original), "same position, dice and turn")
			if original.outcome() != Battle.Outcome.ONGOING:
				break
			_step(original)
			_step(copy)


func test_undo_still_works_after_loading() -> void:
	var game: Battle = GameData.load_battle("first_battle", 1)
	var start: Vector2i = game.units[0].tile
	game.move_unit(game.units[0], Vector2i(2, 5))
	game = _through_json(game)
	check(game.undo_move(game.units[0]), "undo after loading")
	equal(game.units[0].tile, start, "back to the start tile")


func test_damaged_saves_are_refused() -> void:
	var good: Dictionary = JSON.parse_string(JSON.stringify(BattleSave.to_data(GameData.load_battle("first_battle", 1))))
	check(BattleSave.from_data(good) != null, "the undamaged one loads")
	check(BattleSave.from_data({}) == null, "empty")
	for change: Array in [["version", 99], ["map", "nowhere"], ["map", "../units"], ["units", []], ["units", "x"], ["units", [1, 2, 3, 4, 5, 6, 7, 8, 9]],
			["counts_complete", null], ["counts_complete", "yes"]]:
		var bad: Dictionary = good.duplicate(true)
		bad[change[0]] = change[1]
		check(BattleSave.from_data(bad) == null, "bad %s" % change[0])
	for tile: Variant in [[0.0, 3.0], [50.0, 50.0], [4.0, 7.0], null, "here"]:
		var bad: Dictionary = good.duplicate(true)
		bad["units"][0]["tile"] = tile
		check(BattleSave.from_data(bad) == null, "first unit at %s" % str(tile))
	for count: String in ["dealt", "defeated", "taken"]:
		for value: Variant in [-1.0, "3", null]:
			var bad: Dictionary = good.duplicate(true)
			bad["units"][0][count] = value
			check(BattleSave.from_data(bad) == null, "%s is %s" % [count, str(value)])


func _through_json(game: Battle) -> Battle:
	return BattleSave.from_data(JSON.parse_string(JSON.stringify(BattleSave.to_data(game))))


## One unit's action, or the end of the phase.
func _step(game: Battle) -> void:
	for fighter: BattleUnit in game.living(game.phase):
		if game.can_act(fighter):
			_act(game, fighter, EnemyAI.choose(game, fighter))
			return
	game.end_phase()


func _act(game: Battle, fighter: BattleUnit, choice: EnemyAI.Choice) -> void:
	game.move_unit(fighter, choice.tile)
	if choice.target == null or game.attack(fighter, choice.target).is_empty():
		game.wait_unit(fighter)
