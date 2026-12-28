class_name BattleUnit
extends RefCounted
## One fighter during a battle.

enum Team { STUDENTS, ENEMIES }

var id: String
var name: String
var class_id: String
var team: Team
var weapon: Weapon
var tile: Vector2i

var max_hp: int
var strength: int
var magic: int
var skill: int
var speed: int
var defense: int
var resistance: int
var move: int

var hp: int
var has_moved: bool = false
## Where the unit stood before moving this phase, for undo.
var moved_from: Vector2i
var has_acted: bool = false


func is_alive() -> bool:
	return hp > 0


func attack_stat() -> int:
	return magic if weapon.magic else strength


func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)


## Returns the HP actually restored.
func heal(amount: int) -> int:
	var before: int = hp
	hp = mini(max_hp, hp + amount)
	return hp - before
