class_name GameData
extends RefCounted
## Turns the files in data/ into a battle ready to play.


static func load_battle(map_id: String, battle_seed: int) -> Battle:
	var map: Dictionary = read_json("res://data/maps/%s.json" % map_id)
	var rows: Array[String] = []
	rows.assign(map["rows"])
	var units: Array[BattleUnit] = []
	_place(units, map["students"], BattleUnit.Team.STUDENTS)
	_place(units, map["enemies"], BattleUnit.Team.ENEMIES)
	var battle: Battle = Battle.new(BattleGrid.from_rows(rows, load_terrain()), units, battle_seed)
	battle.map_id = map_id
	return battle


## Terrain by its map symbol.
static func load_terrain() -> Dictionary[String, Terrain]:
	var data: Dictionary = read_json("res://data/terrain.json")
	var by_symbol: Dictionary[String, Terrain] = {}
	for id: String in data:
		by_symbol[data[id]["symbol"]] = Terrain.from_data(id, data[id])
	return by_symbol


static func make_unit(unit_id: String, team: BattleUnit.Team) -> BattleUnit:
	var data: Dictionary = read_json("res://data/units.json")[unit_id]
	var class_data: Dictionary = read_json("res://data/classes.json")[data["class"]]
	var weapon_id: String = class_data["weapon"]
	var stats: Dictionary = class_data["stats"].duplicate()
	for stat: String in data["bonus"]:
		stats[stat] += data["bonus"][stat]
	var unit: BattleUnit = BattleUnit.new()
	unit.id = unit_id
	unit.name = data["name"]
	unit.class_id = data["class"]
	unit.team = team
	unit.weapon = Weapon.from_data(weapon_id, read_json("res://data/weapons.json")[weapon_id])
	unit.max_hp = stats["hp"]
	unit.strength = stats["str"]
	unit.magic = stats["mag"]
	unit.skill = stats["skill"]
	unit.speed = stats["speed"]
	unit.defense = stats["def"]
	unit.resistance = stats["res"]
	unit.move = stats["move"]
	unit.hp = unit.max_hp
	return unit


static func class_name_of(class_id: String) -> String:
	return read_json("res://data/classes.json")[class_id]["name"]


static func read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is not Dictionary:
		push_error("Could not read data file: %s" % path)
		return {}
	return parsed


static func _place(units: Array[BattleUnit], entries: Array, team: BattleUnit.Team) -> void:
	for entry: Dictionary in entries:
		var unit: BattleUnit = make_unit(entry["unit"], team)
		unit.tile = Vector2i(int(entry["at"][0]), int(entry["at"][1]))
		units.append(unit)
