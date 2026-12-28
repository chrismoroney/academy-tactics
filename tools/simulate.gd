extends SceneTree
## Plays many battles without graphics and reports balance. Use scripts/simulate.sh.
## Arguments: battles per player style, first seed.
##
## Player styles (enemies always use the real enemy AI):
##   attacker - uses the enemy AI too, always pressing forward
##   patient  - the same, but holds position until something is in reach
##   random   - any legal move; not for balance, only for finding crashes

const TURN_LIMIT: int = 60
const STUDENTS: BattleUnit.Team = BattleUnit.Team.STUDENTS

var problems: Dictionary[String, int] = {}


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var battles: int = args[0].to_int()
	var first_seed: int = args[1].to_int()
	for style: String in ["attacker", "patient", "random"]:
		_report(style, battles, first_seed)
	for problem: String in problems:
		print("PROBLEM %s (%d times)" % [problem, problems[problem]])
	print("SIMULATION %s" % ("OK" if problems.is_empty() else "FOUND PROBLEMS"))
	quit(0 if problems.is_empty() else 1)


func _report(style: String, battles: int, first_seed: int) -> void:
	var wins: int = 0
	var turns: int = 0
	var standing: int = 0
	var flawless: int = 0
	var tally: Dictionary[String, Dictionary] = {}
	var order: Array[String] = []
	for i: int in battles:
		var game: Battle = GameData.load_battle("first_battle", first_seed + i)
		for unit: BattleUnit in game.units:
			if not tally.has(unit.id):
				tally[unit.id] = {"damage": 0, "kills": 0, "alive": 0}
				order.append(unit.id)
		_play(game, style, tally, first_seed + i)
		turns += game.turn
		if game.outcome() == Battle.Outcome.WON:
			wins += 1
			standing += game.living(STUDENTS).size()
			flawless += 1 if game.living(STUDENTS).size() == 4 else 0
		for unit: BattleUnit in game.units:
			tally[unit.id]["alive"] += 1 if unit.is_alive() else 0
	var n: float = battles
	print("== %s: student win rate %.0f%%, %.1f turns, %.1f students left after a win, flawless %.0f%%" % [
		style, 100.0 * wins / n, turns / n, standing / maxf(1.0, wins), 100.0 * flawless / n])
	if style != "random":
		for id: String in order:
			print("   %-15s damage %5.1f   defeats %.2f   survives %3.0f%%" % [
				id, tally[id]["damage"] / n, tally[id]["kills"] / n, 100.0 * tally[id]["alive"] / n])


func _play(game: Battle, style: String, tally: Dictionary[String, Dictionary], battle_seed: int) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = battle_seed
	while game.outcome() == Battle.Outcome.ONGOING and game.turn < TURN_LIMIT:
		for unit: BattleUnit in game.living(game.phase):
			if not game.can_act(unit):
				continue
			var choice: EnemyAI.Choice = EnemyAI.choose(game, unit)
			if unit.team == STUDENTS and style == "patient" and choice.target == null:
				choice.tile = unit.tile
			elif unit.team == STUDENTS and style == "random":
				choice = _random_choice(game, unit, dice)
			_expect(game.move_unit(unit, choice.tile), "a chosen move was refused")
			if choice.target == null:
				_expect(game.wait_unit(unit), "waiting was refused")
			else:
				_fight(game, unit, choice.target, tally)
			_check(game)
		game.end_phase()
	# Two sides that only hold position or wander may never finish, which is fine.
	if style == "attacker":
		_expect(game.outcome() != Battle.Outcome.ONGOING, "a battle never ended")


func _fight(game: Battle, unit: BattleUnit, target: BattleUnit, tally: Dictionary[String, Dictionary]) -> void:
	var before: Dictionary[BattleUnit, int] = {unit: unit.hp, target: target.hp}
	_expect(not game.attack(unit, target).is_empty(), "a chosen attack was refused")
	for pair: Array in [[unit, target], [target, unit]]:
		var dealer: BattleUnit = pair[0]
		var victim: BattleUnit = pair[1]
		tally[dealer.id]["damage"] += before[victim] - victim.hp
		tally[dealer.id]["kills"] += 0 if victim.is_alive() else 1


func _random_choice(game: Battle, unit: BattleUnit, dice: RandomNumberGenerator) -> EnemyAI.Choice:
	var choice: EnemyAI.Choice = EnemyAI.Choice.new()
	var tiles: Array[Vector2i] = game.destinations(unit).keys()
	choice.tile = tiles[dice.randi_range(0, tiles.size() - 1)]
	var targets: Array[BattleUnit] = game.targets_from(unit, choice.tile)
	if not targets.is_empty():
		choice.target = targets[dice.randi_range(0, targets.size() - 1)]
	return choice


## Things that must hold after every single action.
func _check(game: Battle) -> void:
	for unit: BattleUnit in game.units:
		_expect(unit.hp >= 0 and unit.hp <= unit.max_hp, "HP out of range")
		if unit.is_alive():
			_expect(game.grid.terrain_at(unit.tile).passable, "a unit stands in a wall")
			_expect(game.unit_at(unit.tile) == unit, "two units share a tile")
	_expect(BattleSave.from_data(JSON.parse_string(JSON.stringify(BattleSave.to_data(game)))) != null,
		"a battle could not be saved and loaded")


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		problems[problem] = problems.get(problem, 0) + 1
