extends TestCase

const S: BattleUnit.Team = BattleUnit.Team.STUDENTS
const E: BattleUnit.Team = BattleUnit.Team.ENEMIES


func test_class_ranges_match_the_design() -> void:
	var expected: Dictionary = {"maris": [1], "odo": [1], "pell": [2], "quill": [1, 2]}
	for id: String in expected:
		var reach: Array = [0, 1, 2, 3].filter(GameData.make_unit(id, S).weapon.reaches)
		equal(reach, expected[id], "%s attack distances" % id)


func test_distance_is_not_diagonal() -> void:
	equal(BattleGrid.distance(Vector2i(1, 1), Vector2i(2, 2)), 2, "one diagonal step")


func test_tiles_in_range() -> void:
	var field: BattleGrid = grid([".....", ".....", ".....", ".....", "....."])
	equal(field.tiles_in_range(Vector2i(2, 2), 1, 1).size(), 4, "range 1")
	equal(field.tiles_in_range(Vector2i(2, 2), 2, 2).size(), 8, "range 2 only")
	equal(field.tiles_in_range(Vector2i(0, 0), 1, 2).size(), 5, "map edges cut the range off")


func test_targets_are_living_opponents_in_range() -> void:
	var archer: BattleUnit = unit(S, Vector2i(0, 0), {"weapon": weapon(2, 2)})
	var near: BattleUnit = unit(E, Vector2i(1, 0))
	var far: BattleUnit = unit(E, Vector2i(2, 0))
	var friend: BattleUnit = unit(S, Vector2i(0, 2))
	var game: Battle = battle(["....", "....", "...."], [archer, near, far, friend])
	equal(game.targets_from(archer, Vector2i(0, 0)), [far] as Array[BattleUnit], "from here")
	equal(game.targets_from(archer, Vector2i(3, 0)), [near] as Array[BattleUnit], "from another tile")
	far.hp = 0
	equal(game.targets_from(archer, Vector2i(0, 0)).size(), 0, "the fallen are not targets")
	equal(game.attack(archer, near).size(), 0, "attacking out of range is refused")
	check(not archer.has_acted, "a refused attack does not use up the action")
