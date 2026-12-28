class_name Terrain
extends RefCounted
## One kind of tile, as described in data/terrain.json.

var id: String
var name: String
var passable: bool
var move_cost: int
var avoid: int
var defense: int
var heal_percent: int


static func from_data(terrain_id: String, data: Dictionary) -> Terrain:
	var terrain: Terrain = Terrain.new()
	terrain.id = terrain_id
	terrain.name = data["name"]
	terrain.passable = data["passable"]
	terrain.move_cost = data["move_cost"]
	terrain.avoid = data["avoid"]
	terrain.defense = data["defense"]
	terrain.heal_percent = data["heal_percent"]
	return terrain
