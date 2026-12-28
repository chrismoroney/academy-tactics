class_name Combat
extends RefCounted
## Works out a fight. forecast() decides every number and the order of blows;
## resolve() only rolls dice against that same forecast. The preview the player
## sees and the real fight therefore cannot disagree.


class Odds:
	extends RefCounted
	var damage: int
	var hit: int
	var crit: int
	## Number of attacks, 0 if this side cannot attack at this distance.
	var attacks: int


class Forecast:
	extends RefCounted
	var attacker: Odds
	var defender: Odds
	## Order of blows: true = the attacker strikes, false = the defender.
	var order: Array[bool] = []


class Strike:
	extends RefCounted
	var by_attacker: bool
	var hit: bool
	var crit: bool
	var damage: int
	var target_hp_after: int


## Preview `attacker` fighting `defender` from `from_tile`, which may be a tile
## the attacker has not moved to yet.
static func forecast(attacker: BattleUnit, defender: BattleUnit, grid: BattleGrid, from_tile: Vector2i) -> Forecast:
	var steps: int = BattleGrid.distance(from_tile, defender.tile)
	var result: Forecast = Forecast.new()
	result.attacker = _side(attacker, defender, grid.terrain_at(defender.tile), steps)
	result.defender = _side(defender, attacker, grid.terrain_at(from_tile), steps)
	# Attacker, then counterattack, then the faster side's second attack.
	if result.attacker.attacks > 0:
		result.order.append(true)
		if result.defender.attacks > 0:
			result.order.append(false)
		if result.attacker.attacks > 1:
			result.order.append(true)
		if result.defender.attacks > 1:
			result.order.append(false)
	return result


## Roll the fight and apply the damage. Stops as soon as someone falls.
static func resolve(plan: Forecast, attacker: BattleUnit, defender: BattleUnit, rng: RandomNumberGenerator) -> Array[Strike]:
	var strikes: Array[Strike] = []
	for by_attacker: bool in plan.order:
		var side: Odds = plan.attacker if by_attacker else plan.defender
		var target: BattleUnit = defender if by_attacker else attacker
		var strike: Strike = Strike.new()
		strike.by_attacker = by_attacker
		strike.hit = _roll(side.hit, rng)
		strike.crit = strike.hit and _roll(side.crit, rng)
		if strike.hit:
			strike.damage = side.damage * (Formulas.CRIT_MULTIPLIER if strike.crit else 1)
			target.take_damage(strike.damage)
		strike.target_hp_after = target.hp
		strikes.append(strike)
		if not target.is_alive():
			break
	return strikes


static func _side(unit: BattleUnit, target: BattleUnit, target_terrain: Terrain, steps: int) -> Odds:
	var side: Odds = Odds.new()
	if not unit.weapon.reaches(steps):
		return side
	# Defensive terrain strengthens Def only, not Res.
	var guard: int = target.resistance if unit.weapon.magic else target.defense + target_terrain.defense
	side.damage = Formulas.damage(unit.attack_stat(), unit.weapon.might, guard)
	side.hit = Formulas.hit_chance(unit.weapon.hit, unit.skill, target.speed, target_terrain.avoid)
	side.crit = Formulas.crit_chance(unit.skill)
	side.attacks = 2 if Formulas.attacks_twice(unit.speed, target.speed) else 1
	return side


static func _roll(percent: int, rng: RandomNumberGenerator) -> bool:
	return rng.randi_range(1, 100) <= percent
