class_name BattleSave
extends RefCounted
## Turns a battle into plain data and back. Unit stats are not stored: they come
## from data/, so tuning the numbers also applies to a battle in progress.

const VERSION: int = 2
## Saves from before each unit's deeds were counted. They still load, with the
## counts starting from zero and marked as incomplete.
const VERSION_WITHOUT_COUNTS: int = 1


static func to_data(battle: Battle) -> Dictionary:
	var units: Array[Dictionary] = []
	for unit: BattleUnit in battle.units:
		var counts: BattleRecord.Tally = battle.record.tally(unit)
		units.append({"tile": [unit.tile.x, unit.tile.y], "hp": unit.hp, "id": unit.id,
			"has_moved": unit.has_moved, "has_acted": unit.has_acted,
			"moved_from": [unit.moved_from.x, unit.moved_from.y],
			"dealt": counts.dealt, "defeated": counts.defeated, "taken": counts.taken})
	# JSON cannot hold such large whole numbers exactly, so the dice are saved as text.
	return {"version": VERSION, "map": battle.map_id, "turn": battle.turn, "phase": battle.phase,
		"rng_seed": str(battle.rng.seed), "rng_state": str(battle.rng.state), "units": units,
		"counts_complete": battle.record.complete}


## Returns null if the data is damaged or no longer fits the map.
static func from_data(data: Dictionary) -> Battle:
	var version: int = int(data.get("version", 0))
	if version not in [VERSION, VERSION_WITHOUT_COUNTS] or data.get("units") is not Array:
		return null
	var map_id: String = str(data.get("map", ""))
	if not map_id.is_valid_filename() or not FileAccess.file_exists("res://data/maps/%s.json" % map_id):
		return null
	var battle: Battle = GameData.load_battle(map_id, 0)
	var saved: Array = data["units"]
	if saved.size() != battle.units.size():
		return null
	for i: int in saved.size():
		if saved[i] is not Dictionary or not _restore(battle.units[i], saved[i]):
			return null
	for unit: BattleUnit in battle.units:
		if unit.is_alive() and (not battle.grid.contains(unit.tile) \
				or not battle.grid.terrain_at(unit.tile).passable or battle.unit_at(unit.tile) != unit):
			return null
	if version == VERSION_WITHOUT_COUNTS:
		battle.record.complete = false
	elif not _restore_counts(battle, data):
		return null
	battle.turn = maxi(1, int(data.get("turn", 1)))
	battle.phase = BattleUnit.Team.ENEMIES if int(data.get("phase", 0)) == BattleUnit.Team.ENEMIES else BattleUnit.Team.STUDENTS
	battle.rng.seed = str(data.get("rng_seed", "0")).to_int()
	battle.rng.state = str(data.get("rng_state", "0")).to_int()
	return battle


static func _restore(unit: BattleUnit, saved: Dictionary) -> bool:
	if saved.get("id") != unit.id or not _is_tile(saved.get("tile")) or not _is_tile(saved.get("moved_from")):
		return false
	unit.tile = Vector2i(int(saved["tile"][0]), int(saved["tile"][1]))
	unit.moved_from = Vector2i(int(saved["moved_from"][0]), int(saved["moved_from"][1]))
	unit.hp = clampi(int(saved.get("hp", 0)), 0, unit.max_hp)
	unit.has_moved = saved.get("has_moved") == true
	unit.has_acted = saved.get("has_acted") == true
	return true


static func _restore_counts(battle: Battle, data: Dictionary) -> bool:
	if data.get("counts_complete") is not bool:
		return false
	battle.record.complete = data["counts_complete"]
	for i: int in battle.units.size():
		var saved: Dictionary = data["units"][i]
		for count: String in ["dealt", "defeated", "taken"]:
			if saved.get(count) is not float or saved[count] < 0.0:
				return false
		var counts: BattleRecord.Tally = battle.record.tally(battle.units[i])
		counts.dealt = int(saved["dealt"])
		counts.defeated = int(saved["defeated"])
		counts.taken = int(saved["taken"])
	return true


static func _is_tile(value: Variant) -> bool:
	return value is Array and value.size() == 2 and value[0] is float and value[1] is float
