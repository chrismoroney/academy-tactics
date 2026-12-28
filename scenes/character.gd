class_name Character
extends RefCounted
## Who a unit is: portraits, background and things they say. Purely for show;
## it never affects the rules. Units without an entry simply have no character.

const MOODS: Array[String] = ["calm", "hurt", "triumph"]
const EVENTS: Array[String] = ["start", "crit", "hurt", "defeat_enemy", "ally_falls", "fall", "win"]
const EVENT_MOODS: Dictionary[String, String] = {"start": "calm", "crit": "triumph", "hurt": "hurt",
	"defeat_enemy": "triumph", "ally_falls": "hurt", "fall": "hurt", "win": "triumph"}

var id: String
var full_name: String
var title: String
var about: String
var likes: String
var fears: String
var _lines: Dictionary = {}
var _portraits: Dictionary[String, Texture2D] = {}


static func load_all() -> Dictionary[String, Character]:
	var data: Dictionary = GameData.read_json("res://data/characters.json")
	var all: Dictionary[String, Character] = {}
	for character_id: String in data:
		var entry: Dictionary = data[character_id]
		var character: Character = Character.new()
		character.id = character_id
		character.full_name = entry["full_name"]
		character.title = entry["title"]
		character.about = entry["about"]
		character.likes = entry["likes"]
		character.fears = entry["fears"]
		character._lines = entry["lines"]
		for mood: String in MOODS:
			character._portraits[mood] = _find_portrait(character_id, mood)
		all[character_id] = character
	return all


## To change the art, put calm.png, hurt.png and triumph.png in the character's
## folder. PNG and WebP pictures win over the drawn SVG ones.
static func _find_portrait(character_id: String, mood: String) -> Texture2D:
	for extension: String in ["png", "webp", "svg"]:
		var path: String = "res://assets/portraits/%s/%s.%s" % [character_id, mood, extension]
		if ResourceLoader.exists(path):
			return load(path)
	return null


func portrait(mood: String) -> Texture2D:
	return _portraits.get(mood)


func lines(event: String) -> Array:
	return _lines.get(event, [])
