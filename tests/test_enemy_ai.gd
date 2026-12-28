extends TestCase

const S: BattleUnit.Team = BattleUnit.Team.STUDENTS
const E: BattleUnit.Team = BattleUnit.Team.ENEMIES


func test_prefers_a_kill_over_more_damage() -> void:
	var foe: BattleUnit = unit(E, Vector2i(2, 0))
	var weak: BattleUnit = unit(S, Vector2i(0, 0), {"hp": 3})
	var soft: BattleUnit = unit(S, Vector2i(4, 0), {"defense": 0})
	var game: Battle = battle(["....."], [foe, soft, weak])
	equal(EnemyAI.choose(game, foe).target, weak, "finishes off the wounded student")
	weak.hp = 20
	equal(EnemyAI.choose(game, foe).target, soft, "otherwise takes the bigger expected damage")


func test_expected_damage_counts_accuracy() -> void:
	var foe: BattleUnit = unit(E, Vector2i(2, 0))
	var dodgy: BattleUnit = unit(S, Vector2i(0, 0), {"defense": 3, "speed": 30})
	var plain: BattleUnit = unit(S, Vector2i(4, 0))
	equal(EnemyAI.choose(battle(["....."], [foe, dodgy, plain]), foe).target, plain, "a likely hit beats a bigger miss")


func test_archer_shoots_from_where_it_cannot_be_countered() -> void:
	var archer: BattleUnit = unit(E, Vector2i(0, 0), {"weapon": weapon(2, 2)})
	var student: BattleUnit = unit(S, Vector2i(1, 0))
	var choice: EnemyAI.Choice = EnemyAI.choose(battle(["....", "...."], [archer, student]), archer)
	equal(choice.target, student, "backs off and shoots")
	equal(BattleGrid.distance(choice.tile, student.tile), 2, "from exactly 2 tiles")


func test_mage_avoids_the_counterattack() -> void:
	var mage: BattleUnit = unit(E, Vector2i(0, 0), {"weapon": weapon(1, 2, true)})
	var student: BattleUnit = unit(S, Vector2i(3, 0))
	equal(EnemyAI.choose(battle(["...."], [mage, student]), mage).tile, Vector2i(1, 0), "stops 2 tiles away")


func test_advances_around_walls_when_nothing_is_in_reach() -> void:
	var foe: BattleUnit = unit(E, Vector2i(0, 0), {"move": 2})
	var student: BattleUnit = unit(S, Vector2i(2, 0))
	var choice: EnemyAI.Choice = EnemyAI.choose(battle([".#.", ".#.", ".#.", "..."], [foe, student]), foe)
	equal(choice.target, null, "nobody to attack")
	equal(choice.tile, Vector2i(0, 2), "walks down towards the gap, not at the wall")


func test_does_not_waste_attacks_that_cannot_hurt() -> void:
	var foe: BattleUnit = unit(E, Vector2i(0, 0))
	var armoured: BattleUnit = unit(S, Vector2i(1, 0), {"defense": 50})
	equal(EnemyAI.choose(battle(["..."], [foe, armoured]), foe).target, null, "no pointless attack")


func test_full_battles_finish_with_only_legal_actions() -> void:
	for battle_seed: int in 20:
		var game: Battle = GameData.load_battle("first_battle", battle_seed)
		while game.outcome() == Battle.Outcome.ONGOING and game.turn < 60:
			for fighter: BattleUnit in game.living(game.phase):
				if not game.can_act(fighter):
					continue
				var choice: EnemyAI.Choice = EnemyAI.choose(game, fighter)
				check(game.move_unit(fighter, choice.tile), "legal move")
				if choice.target != null:
					check(game.attack(fighter, choice.target).size() > 0, "legal attack")
				else:
					check(game.wait_unit(fighter), "legal wait")
			game.end_phase()
		check(game.outcome() != Battle.Outcome.ONGOING, "battle %d finished" % battle_seed)
