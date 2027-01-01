extends TestCase
## What the end-of-battle summary counts.

const S: BattleUnit.Team = BattleUnit.Team.STUDENTS
const E: BattleUnit.Team = BattleUnit.Team.ENEMIES


func _counts(game: Battle, fighter: BattleUnit) -> Array[int]:
	var tally: BattleRecord.Tally = game.record.tally(fighter)
	return [tally.dealt, tally.defeated, tally.taken]


func test_damage_is_never_more_than_the_target_had_left() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0), {"strength": 50, "weapon": weapon(1, 1, false, 5, 200)})
	var enemy: BattleUnit = unit(E, Vector2i(1, 0), {"hp": 3})
	var game: Battle = battle(["..."], [student, enemy])
	var strikes: Array[Combat.Strike] = game.attack(student, enemy)
	check(strikes[0].damage >= 50, "the blow was far stronger")
	equal(_counts(game, student), [3, 1, 0] as Array[int], "only the 3 HP left count")
	equal(_counts(game, enemy), [0, 0, 3] as Array[int], "the same for the one who fell")


func test_counterattacks_and_second_attacks_count() -> void:
	var sure: Weapon = weapon(1, 1, false, 5, 200)
	# Skill 0 never lands a critical, so each blow does exactly 5.
	var student: BattleUnit = unit(S, Vector2i(0, 0), {"weapon": sure, "skill": 0, "speed": 9})
	var enemy: BattleUnit = unit(E, Vector2i(1, 0), {"weapon": sure, "skill": 0})
	var game: Battle = battle(["..."], [student, enemy])
	game.attack(student, enemy)
	equal(_counts(game, student), [10, 0, 5] as Array[int], "two attacks, one counterattack")
	game.end_phase()
	student.hp = 20
	enemy.hp = 5
	game.attack(enemy, student)
	equal(_counts(game, student), [15, 1, 10] as Array[int], "defeating an attacker by striking back")


func test_misses_and_refused_attacks_count_nothing() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0), {"weapon": weapon(1, 1, false, 5, -100)})
	var enemy: BattleUnit = unit(E, Vector2i(1, 0), {"weapon": weapon(2, 2)})
	var far: BattleUnit = unit(E, Vector2i(4, 0))
	var game: Battle = battle(["....."], [student, enemy, far])
	check(game.attack(student, far).is_empty(), "out of range")
	check(not game.attack(student, enemy).is_empty(), "this one is fought")
	equal(_counts(game, student), [0, 0, 0] as Array[int], "but misses")


func test_counting_does_not_touch_the_dice() -> void:
	for battle_seed: int in 20:
		var game: Battle = GameData.load_battle("first_battle", battle_seed)
		var twin: Battle = GameData.load_battle("first_battle", battle_seed)
		for each: Battle in [game, twin]:
			each.units[0].tile = each.units[4].tile + Vector2i(0, 1)
		game.attack(game.units[0], game.units[4])
		var plan: Combat.Forecast = Combat.forecast(twin.units[0], twin.units[4], twin.grid, twin.units[0].tile)
		Combat.resolve(plan, twin.units[0], twin.units[4], twin.rng)
		equal(game.rng.state, twin.rng.state, "same dice as the bare fight")
		equal([game.units[0].hp, game.units[4].hp], [twin.units[0].hp, twin.units[4].hp], "same HP")


## Whole battles, saved and loaded at every step, against a separate count made
## only from each unit's HP before and after.
func test_whole_battles_add_up_even_when_reloaded() -> void:
	var fights: int = 0
	for battle_seed: int in 10:
		var game: Battle = GameData.load_battle("first_battle", battle_seed)
		var expected: Array[Array] = []
		for i: int in game.units.size():
			expected.append([0, 0, 0])
		while game.outcome() == Battle.Outcome.ONGOING and game.turn < 60:
			for i: int in game.units.size():
				var fighter: BattleUnit = game.units[i]
				if not game.can_act(fighter):
					continue
				var choice: EnemyAI.Choice = EnemyAI.choose(game, fighter)
				game.move_unit(fighter, choice.tile)
				if choice.target == null:
					game.wait_unit(fighter)
				else:
					fights += 1
					var j: int = game.units.find(choice.target)
					var before: Array[int] = [fighter.hp, choice.target.hp]
					game.attack(fighter, choice.target)
					var lost: Array[int] = [before[0] - fighter.hp, before[1] - choice.target.hp]
					expected[i][0] += lost[1]
					expected[i][1] += 0 if choice.target.is_alive() else 1
					expected[i][2] += lost[0]
					expected[j][0] += lost[0]
					expected[j][1] += 0 if fighter.is_alive() else 1
					expected[j][2] += lost[1]
				game = BattleSave.from_data(JSON.parse_string(JSON.stringify(BattleSave.to_data(game))))
			game.end_phase()
		check(game.record.complete, "still complete after loading")
		for i: int in game.units.size():
			equal(Array(_counts(game, game.units[i])), expected[i], "seed %d, %s" % [battle_seed, game.units[i].id])
	check(fights > 100, "enough fights were checked, got %d" % fights)


func test_a_save_from_before_counting_still_loads() -> void:
	var game: Battle = GameData.load_battle("first_battle", 5)
	game.turn = 3
	game.units[0].hp = 7
	game.record.tally(game.units[0]).dealt = 12
	var data: Dictionary = JSON.parse_string(JSON.stringify(BattleSave.to_data(game)))
	data["version"] = 1.0
	data.erase("counts_complete")
	for saved: Dictionary in data["units"]:
		for count: String in ["dealt", "defeated", "taken"]:
			saved.erase(count)
	var loaded: Battle = BattleSave.from_data(data)
	check(loaded != null, "it loads")
	equal([loaded.turn, loaded.units[0].hp, loaded.rng.state], [3, 7, game.rng.state], "the battle is as it was")
	equal(_counts(loaded, loaded.units[0]), [0, 0, 0] as Array[int], "counts start from zero")
	check(not loaded.record.complete, "marked incomplete")
	var again: Battle = BattleSave.from_data(JSON.parse_string(JSON.stringify(BattleSave.to_data(loaded))))
	check(not again.record.complete, "and it stays so once saved again")


func test_standout_rule() -> void:
	var team: Array[BattleUnit] = []
	for i: int in 3:
		team.append(unit(S, Vector2i(i, 0)))
	var record: BattleRecord = BattleRecord.new()
	check(record.standout(team) == null, "nobody before anything happened")
	record.tally(team[2]).taken = 4
	check(record.standout(team) == team[2], "taking damage is better than nothing")
	record.tally(team[1]).dealt = 30
	check(record.standout(team) == team[1], "damage dealt comes before damage taken")
	record.tally(team[0]).defeated = 1
	record.tally(team[0]).dealt = 2
	check(record.standout(team) == team[0], "enemies defeated come first")
	record.tally(team[1]).defeated = 1
	check(record.standout(team) == team[1], "a tie goes to the most damage dealt")
	team[1].hp = 0
	check(record.standout(team) == team[1], "even if they fell")
	record.tally(team[0]).dealt = 30
	record.tally(team[0]).taken = 1
	check(record.standout(team) == team[0], "then to the most damage taken")
	record.tally(team[1]).taken = 1
	check(record.standout(team) == team[0], "then to the first in the list")
