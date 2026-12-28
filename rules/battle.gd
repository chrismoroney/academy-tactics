class_name Battle
extends RefCounted
## A whole battle: units, whose phase it is, and what each unit may still do.
## Knows nothing about scenes or input. Illegal requests are refused and change nothing.

enum Outcome { ONGOING, WON, LOST }

var grid: BattleGrid
var units: Array[BattleUnit] = []
var phase: BattleUnit.Team = BattleUnit.Team.STUDENTS
var turn: int = 1
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(battle_grid: BattleGrid, battle_units: Array[BattleUnit], battle_seed: int) -> void:
	grid = battle_grid
	units = battle_units
	rng.seed = battle_seed


func living(team: BattleUnit.Team) -> Array[BattleUnit]:
	return units.filter(func(unit: BattleUnit) -> bool: return unit.is_alive() and unit.team == team)


func unit_at(tile: Vector2i) -> BattleUnit:
	for unit: BattleUnit in units:
		if unit.is_alive() and unit.tile == tile:
			return unit
	return null


func outcome() -> Outcome:
	if living(BattleUnit.Team.STUDENTS).is_empty():
		return Outcome.LOST
	if living(BattleUnit.Team.ENEMIES).is_empty():
		return Outcome.WON
	return Outcome.ONGOING


## True while the unit still has something to do this phase.
func can_act(unit: BattleUnit) -> bool:
	return outcome() == Outcome.ONGOING and unit.is_alive() and unit.team == phase and not unit.has_acted


## Tiles the unit could stop on, with their movement cost. Allies can be walked
## through but not stopped on; opponents block the way.
func destinations(unit: BattleUnit) -> Dictionary[Vector2i, int]:
	var blocked: Array[Vector2i] = []
	for other: BattleUnit in units:
		if other.is_alive() and other.team != unit.team:
			blocked.append(other.tile)
	var costs: Dictionary[Vector2i, int] = grid.reachable(unit.tile, unit.move, blocked)
	for other: BattleUnit in units:
		if other != unit and other.is_alive():
			costs.erase(other.tile)
	return costs


## Opponents the unit could attack if it stood on `from_tile`.
func targets_from(unit: BattleUnit, from_tile: Vector2i) -> Array[BattleUnit]:
	return units.filter(func(other: BattleUnit) -> bool:
		return other.is_alive() and other.team != unit.team \
			and unit.weapon.reaches(BattleGrid.distance(from_tile, other.tile)))


func move_unit(unit: BattleUnit, to: Vector2i) -> bool:
	if not can_act(unit) or unit.has_moved or not destinations(unit).has(to):
		return false
	unit.tile = to
	unit.has_moved = true
	return true


## Returns the blows struck, or an empty list if the attack is not allowed.
func attack(attacker: BattleUnit, defender: BattleUnit) -> Array[Combat.Strike]:
	if not can_act(attacker) or defender not in targets_from(attacker, attacker.tile):
		return []
	var plan: Combat.Forecast = Combat.forecast(attacker, defender, grid, attacker.tile)
	attacker.has_acted = true
	return Combat.resolve(plan, attacker, defender, rng)


func wait_unit(unit: BattleUnit) -> bool:
	if not can_act(unit):
		return false
	unit.has_acted = true
	return true


## True when every living unit of the current side has acted.
func is_phase_done() -> bool:
	return living(phase).all(func(unit: BattleUnit) -> bool: return unit.has_acted)


## Hand over to the other side. A new turn starts with each student phase.
## Returns the HP each unit recovered from terrain.
func end_phase() -> Dictionary[BattleUnit, int]:
	var healed: Dictionary[BattleUnit, int] = {}
	if outcome() != Outcome.ONGOING:
		return healed
	if phase == BattleUnit.Team.STUDENTS:
		phase = BattleUnit.Team.ENEMIES
	else:
		phase = BattleUnit.Team.STUDENTS
		turn += 1
	for unit: BattleUnit in living(phase):
		unit.has_moved = false
		unit.has_acted = false
		var amount: int = Formulas.terrain_heal(unit.max_hp, grid.terrain_at(unit.tile).heal_percent)
		var restored: int = unit.heal(amount)
		if restored > 0:
			healed[unit] = restored
	return healed
