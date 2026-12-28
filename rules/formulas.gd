class_name Formulas
extends RefCounted
## Every combat number lives here, so balance can be tuned in one place.

const SKILL_HIT_FACTOR: int = 2
const SPEED_AVOID_FACTOR: int = 2
const CRIT_SKILL_DIVISOR: int = 2
const CRIT_MULTIPLIER: int = 3
const DOUBLE_ATTACK_SPEED_LEAD: int = 4


static func damage(attack_stat: int, might: int, guard_stat: int) -> int:
	return maxi(0, attack_stat + might - guard_stat)


static func hit_chance(weapon_hit: int, skill: int, target_speed: int, terrain_avoid: int) -> int:
	var avoid: int = SPEED_AVOID_FACTOR * target_speed + terrain_avoid
	return clampi(weapon_hit + SKILL_HIT_FACTOR * skill - avoid, 0, 100)


static func crit_chance(skill: int) -> int:
	@warning_ignore("integer_division")
	return clampi(skill / CRIT_SKILL_DIVISOR, 0, 100)


static func attacks_twice(speed: int, opponent_speed: int) -> bool:
	return speed - opponent_speed >= DOUBLE_ATTACK_SPEED_LEAD


## Rounds down, but healing terrain always gives at least 1 HP.
static func terrain_heal(max_hp: int, percent: int) -> int:
	if percent <= 0:
		return 0
	@warning_ignore("integer_division")
	return maxi(1, max_hp * percent / 100)
