class_name BattleRecord
extends RefCounted
## Counts what each unit really did in a battle, for the summary at the end.
## It only watches: nothing here changes the fight or rolls dice.


class Tally:
	extends RefCounted
	## Health really taken from opponents, never more than they had left.
	var dealt: int = 0
	## Opponents who fell to this unit's blows, counterattacks included.
	var defeated: int = 0
	## Health really lost in fights. Healing does not reduce it.
	var taken: int = 0


## False if the battle was saved before counting existed, so fights are missing.
var complete: bool = true
var _tallies: Dictionary[BattleUnit, Tally] = {}


func tally(unit: BattleUnit) -> Tally:
	if not _tallies.has(unit):
		_tallies[unit] = Tally.new()
	return _tallies[unit]


## Add one finished fight. The HP values are those from before the first blow.
func add_fight(attacker: BattleUnit, defender: BattleUnit, attacker_hp: int, defender_hp: int,
		strikes: Array[Combat.Strike]) -> void:
	var hp: Dictionary[BattleUnit, int] = {attacker: attacker_hp, defender: defender_hp}
	for strike: Combat.Strike in strikes:
		var striker: BattleUnit = attacker if strike.by_attacker else defender
		var target: BattleUnit = defender if strike.by_attacker else attacker
		# strike.damage can be more than the target had left, so compare its HP.
		var lost: int = hp[target] - strike.target_hp_after
		hp[target] = strike.target_hp_after
		tally(striker).dealt += lost
		tally(target).taken += lost
		if strike.target_hp_after == 0:
			tally(striker).defeated += 1


## The standout is whoever defeated the most opponents. If that is a tie, whoever
## dealt the most damage; if still a tie, whoever took the most damage for the
## others; and then whoever comes first in the list. Someone who fell can be the
## standout too. Null if nothing at all was counted for any of them.
func standout(units: Array[BattleUnit]) -> BattleUnit:
	var best: BattleUnit = null
	var best_score: Array[int] = [0, 0, 0]
	for unit: BattleUnit in units:
		var counts: Tally = tally(unit)
		var score: Array[int] = [counts.defeated, counts.dealt, counts.taken]
		# Lists compare by their first number, then the second, then the third.
		if score > best_score:
			best = unit
			best_score = score
	return best
