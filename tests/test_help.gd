extends TestCase


func _terrain(changes: Dictionary) -> Terrain:
	var data: Dictionary = {"name": "Test", "passable": true, "move_cost": 1, "avoid": 0, "defense": 0, "heal_percent": 0}
	data.merge(changes, true)
	return Terrain.from_data("test", data)


func test_terrain_help_follows_the_data() -> void:
	equal(HelpCard.terrain_text(_terrain({})), "", "ground without effects needs no help")
	check("Nobody can walk through" in HelpCard.terrain_text(_terrain({"passable": false})), "a wall")
	var words: Dictionary[String, String] = {"move_cost": "uses %d movement", "avoid": "%d%% taken off",
		"defense": "+%d defense", "heal_percent": "heals %d%%"}
	for property: String in words:
		for number: int in [3, 17]:
			var text: String = HelpCard.terrain_text(_terrain({property: number}))
			check(words[property] % number in text, "%s %d: %s" % [property, number, text])
			for other: String in words:
				if other != property:
					check(words[other].get_slice("%d", 1).strip_edges() not in text, "%s does not mention %s" % [property, other])


func test_every_special_tile_is_explained() -> void:
	for terrain: Terrain in GameData.load_terrain().values():
		equal(HelpCard.terrain_text(terrain) == "", terrain.id == "plain", "%s has help" % terrain.id)


## The help says arrows and spells pass walls, and that defense ignores magic.
func test_claims_about_walls_and_forts_are_true() -> void:
	var archer: BattleUnit = unit(BattleUnit.Team.STUDENTS, Vector2i(0, 0), {"weapon": weapon(2, 2)})
	var foe: BattleUnit = unit(BattleUnit.Team.ENEMIES, Vector2i(2, 0))
	var game: Battle = battle([".#o"] as Array[String], [archer, foe] as Array[BattleUnit])
	check(foe in game.targets_from(archer, archer.tile), "a bow reaches past a wall")
	var arrow: int = Combat.forecast(archer, foe, game.grid, archer.tile).attacker.damage
	archer.weapon = weapon(2, 2, true)
	var spell: int = Combat.forecast(archer, foe, game.grid, archer.tile).attacker.damage
	equal(spell - arrow, game.grid.terrain_at(foe.tile).defense, "the fort only helps against weapons")
