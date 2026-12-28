extends TestCase

const S: BattleUnit.Team = BattleUnit.Team.STUDENTS
const E: BattleUnit.Team = BattleUnit.Team.ENEMIES


func test_open_ground_is_a_diamond() -> void:
	var costs: Dictionary[Vector2i, int] = grid([".....", ".....", ".....", ".....", "....."]).reachable(Vector2i(2, 2), 2, [])
	equal(costs.size(), 13, "tiles within 2 steps")
	equal(costs[Vector2i(2, 2)], 0, "standing still is free")
	check(not costs.has(Vector2i(4, 4)), "a diagonal corner is 4 steps away")


func test_forest_costs_two() -> void:
	var field: BattleGrid = grid([".f."])
	equal(field.reachable(Vector2i(0, 0), 2, [])[Vector2i(1, 0)], 2, "entering forest")
	check(not field.reachable(Vector2i(0, 0), 1, []).has(Vector2i(1, 0)), "1 move cannot enter forest")
	equal(field.reachable(Vector2i(1, 0), 1, []).get(Vector2i(0, 0)), 1, "leaving forest costs the next tile only")


func test_cheapest_route_wins() -> void:
	# Straight through three forests costs 7; the longer road below costs 6.
	var costs: Dictionary[Vector2i, int] = grid([".fff.", "....."]).reachable(Vector2i(0, 0), 9, [])
	equal(costs[Vector2i(4, 0)], 6, "far side by road")


func test_walls_block() -> void:
	var costs: Dictionary[Vector2i, int] = grid([".#.", ".#.", "..."]).reachable(Vector2i(0, 0), 9, [])
	check(not costs.has(Vector2i(1, 0)), "cannot enter a wall")
	equal(costs[Vector2i(2, 0)], 6, "must walk around the wall")


func test_pass_allies_but_not_enemies() -> void:
	var mover: BattleUnit = unit(S, Vector2i(0, 0))
	var ally: BattleUnit = unit(S, Vector2i(1, 0))
	var foe: BattleUnit = unit(E, Vector2i(3, 0))
	var game: Battle = battle(["....."], [mover, ally, foe])
	var tiles: Dictionary[Vector2i, int] = game.destinations(mover)
	check(tiles.has(Vector2i(2, 0)), "walks through an ally")
	check(not tiles.has(Vector2i(1, 0)), "cannot stop on an ally")
	check(not tiles.has(Vector2i(3, 0)), "cannot stop on an enemy")
	check(not tiles.has(Vector2i(4, 0)), "cannot walk through an enemy")
	check(tiles.has(Vector2i(0, 0)), "may stay put")
	foe.hp = 0
	check(game.destinations(mover).has(Vector2i(4, 0)), "the fallen do not block")


func test_move_once_and_only_if_legal() -> void:
	var mover: BattleUnit = unit(S, Vector2i(0, 0), {"move": 2})
	var game: Battle = battle(["....."], [mover, unit(E, Vector2i(4, 0))])
	check(not game.move_unit(mover, Vector2i(3, 0)), "too far is refused")
	equal(mover.tile, Vector2i(0, 0), "a refused move changes nothing")
	check(game.move_unit(mover, Vector2i(2, 0)), "legal move")
	equal(mover.tile, Vector2i(2, 0), "position after moving")
	check(not game.move_unit(mover, Vector2i(1, 0)), "second move is refused")
