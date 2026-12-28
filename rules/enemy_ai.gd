class_name EnemyAI
extends RefCounted
## Chooses what one unit does: a kill if possible, then the best expected
## damage, otherwise a step towards the nearest opponent. It only decides; the
## caller carries the choice out. Works for either team, so battles can be simulated.


class Choice:
	extends RefCounted
	var tile: Vector2i
	## Null means move only.
	var target: BattleUnit


static func choose(battle: Battle, unit: BattleUnit) -> Choice:
	var options: Dictionary[Vector2i, int] = battle.destinations(unit)
	var best: Choice = null
	var best_score: Array[float] = []
	for tile: Vector2i in options:
		for target: BattleUnit in battle.targets_from(unit, tile):
			var plan: Combat.Forecast = Combat.forecast(unit, target, battle.grid, tile)
			var expected: float = expected_damage(plan.attacker, target.hp)
			if expected <= 0.0:
				continue
			# Compared left to right: kill, damage dealt, damage taken, steps walked.
			var score: Array[float] = [
				1.0 if can_kill(plan.attacker, target.hp) else 0.0,
				expected,
				-expected_damage(plan.defender, unit.hp),
				-float(options[tile])]
			if best == null or _beats(score, best_score):
				best = Choice.new()
				best.tile = tile
				best.target = target
				best_score = score
	return best if best != null else _advance(battle, unit, options)


## True if landing every attack, without a critical, would defeat the target.
static func can_kill(odds: Combat.Odds, target_hp: int) -> bool:
	return odds.hit > 0 and odds.damage * odds.attacks >= target_hp


## Average damage, counting misses and criticals, but never more than the target has left.
static func expected_damage(odds: Combat.Odds, target_hp: int) -> float:
	var crit_bonus: float = 1.0 + (Formulas.CRIT_MULTIPLIER - 1) * odds.crit / 100.0
	return minf(target_hp, odds.damage * odds.attacks * odds.hit / 100.0 * crit_bonus)


static func _advance(battle: Battle, unit: BattleUnit, options: Dictionary[Vector2i, int]) -> Choice:
	var choice: Choice = Choice.new()
	choice.tile = unit.tile
	var best: Array[float] = []
	for other: BattleUnit in battle.units:
		if not other.is_alive() or other.team == unit.team:
			continue
		# Walking cost from the opponent outwards, around walls.
		var trail: Dictionary[Vector2i, int] = battle.grid.reachable(other.tile, 9999, [])
		for tile: Vector2i in options:
			if not trail.has(tile):
				continue
			var score: Array[float] = [-float(trail[tile]), -float(options[tile])]
			if best.is_empty() or _beats(score, best):
				best = score
				choice.tile = tile
	return choice


static func _beats(a: Array[float], b: Array[float]) -> bool:
	for i: int in a.size():
		if not is_equal_approx(a[i], b[i]):
			return a[i] > b[i]
	return false
