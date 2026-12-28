class_name SoundBox
extends Node
## Plays the short effects in assets/sounds/ and remembers whether they are muted.

const NAMES: Array[String] = ["move", "hit", "crit", "miss", "fall", "win", "lose"]

var settings_path: String = "user://settings.cfg"
var muted: bool = false
var _players: Dictionary[String, AudioStreamPlayer] = {}


func _ready() -> void:
	for sound: String in NAMES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = load("res://assets/sounds/%s.wav" % sound)
		add_child(player)
		_players[sound] = player
	var settings: ConfigFile = ConfigFile.new()
	if settings.load(settings_path) == OK:
		muted = settings.get_value("sound", "muted", false) == true


func play(sound: String) -> void:
	if not muted:
		_players[sound].play()


func toggle_mute() -> void:
	muted = not muted
	if muted:
		for player: AudioStreamPlayer in _players.values():
			player.stop()
	var settings: ConfigFile = ConfigFile.new()
	settings.set_value("sound", "muted", muted)
	if settings.save(settings_path) != OK:
		push_warning("Could not save the sound setting")
