extends TestCase

const S: BattleUnit.Team = BattleUnit.Team.STUDENTS
const E: BattleUnit.Team = BattleUnit.Team.ENEMIES
const HERE: Vector2i = Vector2i(0, 0)
const NEXT: Vector2i = Vector2i(1, 0)


func plan(a: BattleUnit, d: BattleUnit, rows: Array[String] = ["..."]) -> Combat.Forecast:
	return Combat.forecast(a, d, grid(rows), a.tile)


func test_formulas() -> void:
	equal(Formulas.damage(7, 6, 5), 8, "damage")
	equal(Formulas.damage(1, 2, 9), 0, "damage is never negative")
	equal(Formulas.hit_chance(80, 5, 6, 20), 58, "80 + 2x5 - (2x6 + 20)")
	equal(Formulas.hit_chance(90, 20, 0, 0), 100, "hit tops out at 100")
	equal(Formulas.hit_chance(10, 0, 20, 20), 0, "hit bottoms out at 0")
	equal(Formulas.crit_chance(9), 4, "crit rounds down")


func test_physical_uses_def_and_magic_uses_res() -> void:
	var target: BattleUnit = unit(E, NEXT, {"defense": 8, "resistance": 1})
	var fighter: BattleUnit = unit(S, HERE, {"strength": 6, "magic": 9})
	equal(plan(fighter, target).attacker.damage, 3, "Str 6 + 5 - Def 8")
	fighter.weapon = weapon(1, 2, true)
	equal(plan(fighter, target).attacker.damage, 13, "Mag 9 + 5 - Res 1")


func test_terrain_protects_whoever_stands_on_it() -> void:
	var a: BattleUnit = unit(S, HERE)
	var d: BattleUnit = unit(E, NEXT)
	equal(plan(a, d, [".."]).attacker.hit, 80, "hit on plain")
	equal(plan(a, d, [".f"]).attacker.hit, 60, "forest gives the defender 20 avoid")
	equal(plan(a, d, ["f."]).defender.hit, 60, "forest also protects the attacker from the counter")
	equal(plan(a, d, [".o"]).attacker.damage, 3, "fort gives +2 defense")
	a.weapon = weapon(1, 1, true)
	equal(plan(a, d, [".o"]).attacker.damage, 5, "fort does not raise resistance")


func test_doubling_needs_exactly_four_more_speed() -> void:
	var a: BattleUnit = unit(S, HERE, {"speed": 8})
	var d: BattleUnit = unit(E, NEXT)
	equal(plan(a, d).order, [true, false] as Array[bool], "3 faster: one attack each")
	a.speed = 9
	equal(plan(a, d).order, [true, false, true] as Array[bool], "4 faster: attacks twice")
	a.speed = 1
	equal(plan(a, d).order, [true, false, false] as Array[bool], "a faster defender counters twice")


func test_counterattack_needs_range() -> void:
	var sword: BattleUnit = unit(S, HERE)
	var archer: BattleUnit = unit(E, NEXT, {"weapon": weapon(2, 2), "speed": 20})
	var forecast: Combat.Forecast = plan(sword, archer)
	equal(forecast.defender.attacks, 0, "an archer cannot counter an adjacent attacker")
	equal(forecast.order, [true] as Array[bool], "so only the attacker strikes")
	archer.tile = Vector2i(2, 0)
	equal(plan(archer, sword).order, [true, true] as Array[bool], "a fast archer strikes twice, uncountered")
	sword.weapon = weapon(1, 2, true)
	equal(plan(archer, sword).defender.attacks, 1, "a mage can counter at range 2")


func test_forecast_from_a_tile_not_moved_to_yet() -> void:
	var a: BattleUnit = unit(S, HERE)
	var d: BattleUnit = unit(E, Vector2i(2, 0))
	var forecast: Combat.Forecast = Combat.forecast(a, d, grid([".f."]), NEXT)
	equal(forecast.attacker.attacks, 1, "in reach from the planned tile")
	equal(forecast.defender.hit, 60, "uses the planned tile's forest")
	equal(a.tile, HERE, "previewing does not move anyone")
	equal(d.hp, 20, "previewing does not hurt anyone")


func test_real_fight_matches_the_forecast() -> void:
	var a: BattleUnit = unit(S, HERE, {"speed": 9, "skill": 0, "weapon": weapon(1, 1, false, 5, 200)})
	var d: BattleUnit = unit(E, NEXT, {"skill": 0, "weapon": weapon(1, 1, false, 7, 200)})
	var game: Battle = battle([".."], [a, d])
	var forecast: Combat.Forecast = plan(a, d, [".."])
	var strikes: Array[Combat.Strike] = game.attack(a, d)
	equal(strikes.size(), forecast.order.size(), "number of blows")
	equal(d.hp, 20 - 2 * forecast.attacker.damage, "defender HP")
	equal(a.hp, 20 - forecast.defender.damage, "attacker HP")


func test_crit_triples_and_miss_does_nothing() -> void:
	var a: BattleUnit = unit(S, HERE, {"skill": 200})
	var d: BattleUnit = unit(E, NEXT, {"max_hp": 50, "skill": 0, "weapon": weapon(1, 1, false, 5, 0)})
	var strikes: Array[Combat.Strike] = battle([".."], [a, d]).attack(a, d)
	check(strikes[0].crit, "100% crit chance always crits")
	equal(d.hp, 35, "5 damage tripled")
	check(not strikes[1].hit, "0% hit chance always misses")
	equal(a.hp, 20, "a miss does no damage")


func test_fight_stops_when_someone_falls() -> void:
	var a: BattleUnit = unit(S, HERE, {"speed": 20, "skill": 50})
	var d: BattleUnit = unit(E, NEXT, {"hp": 1})
	var strikes: Array[Combat.Strike] = battle([".."], [a, d]).attack(a, d)
	equal(strikes.size(), 1, "no counterattack or second attack after a kill")
	equal(d.hp, 0, "HP stops at 0")


func test_same_seed_same_fight() -> void:
	equal(_hit_pattern(7), _hit_pattern(7), "same seed")
	check(_hit_pattern(7) != _hit_pattern(8), "different seeds differ")


func test_hit_rate_is_honest() -> void:
	var hits: int = _hit_pattern(42, 5000).count(true)
	check(absi(hits - 3500) < 150, "70%% should hit about 3500 of 5000, got %d" % hits)


func test_zero_never_hits_and_hundred_always_does() -> void:
	equal(_hit_pattern(3, 3000, 0).count(true), 0, "hits at 0%")
	equal(_hit_pattern(3, 3000, 100).count(true), 3000, "hits at 100%")


func _hit_pattern(battle_seed: int, fights: int = 60, chance: int = 70) -> Array[bool]:
	var pattern: Array[bool] = []
	var a: BattleUnit = unit(S, HERE, {"weapon": weapon(1, 1, false, 0, chance), "strength": 0})
	var d: BattleUnit = unit(E, NEXT, {"weapon": weapon(2, 2)})
	var game: Battle = battle([".."], [a, d], battle_seed)
	for i: int in fights:
		a.has_acted = false
		pattern.append(game.attack(a, d)[0].hit)
	return pattern
