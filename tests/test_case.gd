class_name TestCase
extends RefCounted
## Base for test files: every method starting with "test_" is run on a fresh copy.

var checks: int = 0
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s: expected %s, got %s" % [message, expected, actual])


## A plain unit for tests. Override any property, e.g. {"speed": 9}.
func unit(team: BattleUnit.Team, tile: Vector2i, changes: Dictionary = {}) -> BattleUnit:
	var made: BattleUnit = BattleUnit.new()
	made.weapon = weapon()
	made.team = team
	made.tile = tile
	made.max_hp = 20
	made.strength = 5
	made.magic = 5
	made.skill = 5
	made.speed = 5
	made.defense = 5
	made.resistance = 5
	made.move = 4
	for property: String in changes:
		made.set(property, changes[property])
	made.hp = changes.get("hp", made.max_hp)
	return made


func weapon(min_range: int = 1, max_range: int = 1, magic: bool = false, might: int = 5, hit: int = 80) -> Weapon:
	return Weapon.from_data("test", {"name": "Test", "might": might, "hit": hit,
		"min_range": min_range, "max_range": max_range, "magic": magic})


func grid(rows: Array[String]) -> BattleGrid:
	return BattleGrid.from_rows(rows, GameData.load_terrain())


func battle(rows: Array[String], units: Array[BattleUnit], battle_seed: int = 1) -> Battle:
	return Battle.new(grid(rows), units, battle_seed)
