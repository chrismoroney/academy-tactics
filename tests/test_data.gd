extends TestCase


func test_first_battle_matches_the_scope() -> void:
	var game: Battle = GameData.load_battle("first_battle", 1)
	equal(Vector2i(game.grid.width, game.grid.height), Vector2i(7, 9), "map size")
	equal(game.living(BattleUnit.Team.STUDENTS).size(), 4, "students")
	equal(game.living(BattleUnit.Team.ENEMIES).size(), 5, "enemies")
	var used: Array[Vector2i] = []
	for fighter: BattleUnit in game.units:
		check(game.grid.contains(fighter.tile) and game.grid.terrain_at(fighter.tile).passable, "%s starts on open ground" % fighter.id)
		check(fighter.tile not in used, "%s has its own tile" % fighter.id)
		used.append(fighter.tile)
		for stat: String in ["max_hp", "strength", "magic", "skill", "speed", "defense", "resistance", "move"]:
			check(fighter.get(stat) >= 0, "%s %s is not negative" % [fighter.id, stat])


func test_the_two_sides_can_reach_each_other() -> void:
	var game: Battle = GameData.load_battle("first_battle", 1)
	var open: Dictionary[Vector2i, int] = game.grid.reachable(game.units[0].tile, 99, [])
	for fighter: BattleUnit in game.units:
		check(open.has(fighter.tile), "%s can be reached" % fighter.id)


func test_terrain_matches_the_design() -> void:
	var by_symbol: Dictionary[String, Terrain] = GameData.load_terrain()
	equal([by_symbol["f"].move_cost, by_symbol["f"].avoid], [2, 20], "forest")
	equal(by_symbol["#"].passable, false, "wall")
	equal([by_symbol["o"].defense, by_symbol["o"].heal_percent], [2, 10], "fort")


func test_class_identities() -> void:
	var team: BattleUnit.Team = BattleUnit.Team.STUDENTS
	var lance: BattleUnit = GameData.make_unit("odo", team)
	var mage: BattleUnit = GameData.make_unit("quill", team)
	check(mage.weapon.magic, "mages hit resistance")
	for id: String in ["maris", "pell", "quill"]:
		check(GameData.make_unit(id, team).defense < lance.defense, "the lance has more defense than %s" % id)
	for id: String in ["maris", "odo", "pell"]:
		check(GameData.make_unit(id, team).max_hp > mage.max_hp, "the mage has less HP than %s" % id)


func test_unit_bonus_is_added_to_class_stats() -> void:
	var data: Dictionary = GameData.read_json("res://data/units.json")
	for id: String in data:
		var stats: Dictionary = GameData.read_json("res://data/classes.json")[data[id]["class"]]["stats"]
		var made: BattleUnit = GameData.make_unit(id, BattleUnit.Team.ENEMIES)
		equal(made.max_hp, int(stats["hp"] + data[id]["bonus"].get("hp", 0)), "%s HP" % id)
		equal(made.defense, int(stats["def"] + data[id]["bonus"].get("def", 0)), "%s Def" % id)
		equal(made.hp, made.max_hp, "%s starts unhurt" % id)
