class_name Weapon
extends RefCounted
## A weapon, as described in data/weapons.json.

var id: String
var name: String
var might: int
var hit: int
var min_range: int
var max_range: int
## Magic weapons use Mag against Res. Others use Str against Def.
var magic: bool


static func from_data(weapon_id: String, data: Dictionary) -> Weapon:
	var weapon: Weapon = Weapon.new()
	weapon.id = weapon_id
	weapon.name = data["name"]
	weapon.might = data["might"]
	weapon.hit = data["hit"]
	weapon.min_range = data["min_range"]
	weapon.max_range = data["max_range"]
	weapon.magic = data["magic"]
	return weapon


func reaches(distance: int) -> bool:
	return distance >= min_range and distance <= max_range
