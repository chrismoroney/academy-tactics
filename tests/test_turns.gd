extends TestCase

const S: BattleUnit.Team = BattleUnit.Team.STUDENTS
const E: BattleUnit.Team = BattleUnit.Team.ENEMIES


func test_students_go_first_then_enemies() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0))
	var enemy: BattleUnit = unit(E, Vector2i(4, 0))
	var game: Battle = battle(["....."], [student, enemy])
	equal(game.phase, S, "first phase")
	check(not game.wait_unit(enemy), "enemies cannot act in the student phase")
	game.end_phase()
	equal(game.phase, E, "second phase")
	equal(game.turn, 1, "still turn 1")
	check(not game.move_unit(student, Vector2i(1, 0)), "students cannot move in the enemy phase")
	game.end_phase()
	equal(game.phase, S, "back to students")
	equal(game.turn, 2, "a new turn")


func test_acting_ends_a_units_turn() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0))
	var other: BattleUnit = unit(S, Vector2i(0, 1))
	var game: Battle = battle([".....", "....."], [student, other, unit(E, Vector2i(4, 0))])
	check(game.wait_unit(student), "waiting is allowed without moving")
	check(not game.move_unit(student, Vector2i(1, 0)), "no moving after acting")
	check(not game.wait_unit(student), "no acting twice")
	check(not game.is_phase_done(), "one student is left")
	game.move_unit(other, Vector2i(1, 1))
	check(not game.is_phase_done(), "moving alone does not finish a unit")
	game.wait_unit(other)
	check(game.is_phase_done(), "everyone has acted")
	game.end_phase()
	game.end_phase()
	check(game.can_act(student), "ready again next turn")
	check(game.move_unit(other, Vector2i(2, 1)), "can move again next turn")


func test_move_then_attack() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0))
	var enemy: BattleUnit = unit(E, Vector2i(3, 0))
	var game: Battle = battle(["...."], [student, enemy])
	equal(game.attack(student, enemy).size(), 0, "too far before moving")
	game.move_unit(student, Vector2i(2, 0))
	check(game.attack(student, enemy).size() > 0, "attack after moving")
	equal(game.attack(student, enemy).size(), 0, "no second attack")


func test_fort_heals_at_the_start_of_own_phase_only() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0), {"hp": 5})
	var enemy: BattleUnit = unit(E, Vector2i(2, 0), {"max_hp": 29, "hp": 28})
	var game: Battle = battle(["o.o"], [student, enemy])
	var healed: Dictionary[BattleUnit, int] = game.end_phase()
	equal(student.hp, 5, "students do not heal at the start of the enemy phase")
	equal(enemy.hp, 29, "healing never goes over max HP")
	equal(healed.get(enemy), 1, "reports the HP really restored")
	game.end_phase()
	equal(student.hp, 7, "10% of 20 HP")
	equal(Formulas.terrain_heal(29, 10), 2, "rounds down")
	equal(Formulas.terrain_heal(5, 10), 1, "at least 1")
	equal(Formulas.terrain_heal(20, 0), 0, "ordinary ground does not heal")


func test_win_and_lose() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0))
	var enemy: BattleUnit = unit(E, Vector2i(1, 0))
	var second: BattleUnit = unit(E, Vector2i(2, 0))
	var game: Battle = battle(["..."], [student, enemy, second])
	enemy.hp = 0
	equal(game.outcome(), Battle.Outcome.ONGOING, "one enemy left")
	second.hp = 0
	equal(game.outcome(), Battle.Outcome.WON, "all enemies down")
	check(not game.move_unit(student, Vector2i(1, 0)), "nothing happens after the battle ends")
	game.end_phase()
	equal(game.phase, S, "phases stop too")
	second.hp = 5
	student.hp = 0
	equal(game.outcome(), Battle.Outcome.LOST, "all students down")


func test_losing_to_a_counterattack() -> void:
	var student: BattleUnit = unit(S, Vector2i(0, 0), {"hp": 1, "weapon": weapon(1, 1, false, 5, 0)})
	var enemy: BattleUnit = unit(E, Vector2i(1, 0), {"weapon": weapon(1, 1, false, 5, 200)})
	var game: Battle = battle([".."], [student, enemy])
	game.attack(student, enemy)
	equal(game.outcome(), Battle.Outcome.LOST, "the last student fell to a counterattack")


func test_next_student_goes_around_in_order() -> void:
	var enemy: BattleUnit = unit(E, Vector2i(4, 0))
	var a: BattleUnit = unit(S, Vector2i(3, 0))
	var b: BattleUnit = unit(S, Vector2i(0, 0))
	var c: BattleUnit = unit(S, Vector2i(1, 0))
	var game: Battle = battle(["....."], [enemy, a, b, c])
	equal(BattleScreen.next_student(game, null), a, "the first when nobody is selected")
	equal(BattleScreen.next_student(game, a), b, "list order, not position")
	equal(BattleScreen.next_student(game, c), a, "round to the first, never an enemy")
	b.hp = 0
	equal(BattleScreen.next_student(game, a), c, "passes over the fallen")
	game.wait_unit(c)
	equal(BattleScreen.next_student(game, a), a, "the only one left")
	game.wait_unit(a)
	equal(BattleScreen.next_student(game, null), null, "nobody left")
	game.end_phase()
	equal(BattleScreen.next_student(game, null), null, "never an enemy in the enemy phase")
	game.end_phase()
	equal(BattleScreen.next_student(game, null), a, "ready again next turn")
	enemy.hp = 0
	equal(BattleScreen.next_student(game, null), null, "nobody once the battle is over")
