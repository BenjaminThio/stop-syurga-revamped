extends Node
## Autoload `Save`. Owns the player's profile, settings and online record, and keeps them on disk.

## Written by version 2.x. It is read once to migrate, and never modified.
const LEGACY_SAVE_PATH: String = "user://stop_syurga.save"

## Tests use another file.
var save_path: String = "user://stop_syurga_v3.save"
var profile: PlayerProfile = PlayerProfile.new()
var settings: GameSettings = GameSettings.new()
var leaderboard: LeaderboardRecord = LeaderboardRecord.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	Lang.index = settings.language
	Controls.apply_bindings(settings.bindings)
	Audio.apply_volumes(settings)


func _process(delta: float) -> void:
	profile.playtime += delta


func _notification(what: int) -> void:
	# A phone may end a paused app at any time, without another notification.
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		write()


## Saves to a temporary file first, so a crash or a full disk can never destroy the old save.
func write() -> void:
	settings.language = Lang.index
	settings.bindings = Controls.bindings()
	var temporary_path: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write the save file: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_var({
		"profile": profile.to_dictionary(),
		"settings": settings.to_dictionary(),
		"leaderboard": leaderboard.to_dictionary(),
	})
	file.close()
	if _read(temporary_path, false).is_empty():
		push_error("The save file was not written completely. The old one is kept.")
		return
	var error: Error = DirAccess.rename_absolute(temporary_path, save_path)
	if error != OK:
		push_error("Cannot replace the save file: %s" % error_string(error))


## Starts over with a new name. Settings, language, key bindings and the online record are kept.
func start_new_game(player_name: String) -> void:
	profile = PlayerProfile.new()
	profile.name = player_name
	write()


func _load() -> void:
	# Windows removes the old file before it renames the new one. If the computer stops in between,
	# only the temporary file is left.
	for path: String in [save_path, save_path + ".tmp"] as Array[String]:
		var data: Dictionary = _read(path, false)
		if not data.is_empty():
			_apply(data)
			return
	if FileAccess.file_exists(LEGACY_SAVE_PATH):
		_apply(_convert_legacy(_read(LEGACY_SAVE_PATH, true)))


func _apply(data: Dictionary) -> void:
	profile.from_dictionary(_section(data, "profile"))
	settings.from_dictionary(_section(data, "settings"))
	leaderboard.from_dictionary(_section(data, "leaderboard"))
	if not data.has("leaderboard") and profile.experience > PlayerProfile.STARTING_EXPERIENCE:
		# The save file is older than the online ranking.
		leaderboard.improve(profile.experience, profile.name)


## A damaged part must not stop the others from being loaded.
func _section(data: Dictionary, key: String) -> Dictionary:
	var section: Variant = data.get(key)
	return section if section is Dictionary else {}


func _read(path: String, allow_objects: bool) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8:
		return {}
	var data: Variant = file.get_var(allow_objects)
	return data if data is Dictionary else {}


func _convert_legacy(old: Dictionary) -> Dictionary:
	var player: Dictionary = old.get("player", {})
	var old_settings: Dictionary = old.get("settings", {})
	var single_attack: Dictionary = old.get("single_attack", {})
	var bindings: Dictionary = {}
	var old_bindings: Dictionary = old_settings.get("input_map", {})
	for action: String in old_bindings:
		var keycodes: Array[int] = []
		for event: Variant in old_bindings[action]:
			var key: InputEventKey = event as InputEventKey
			if key != null:
				keycodes.append(Controls.physical_keycode(key))
		bindings[action] = keycodes
	old_settings.merge({"endless": single_attack.get("endless", false), "bindings": bindings})
	player.merge({
		"experience": player.get("exp", PlayerProfile.STARTING_EXPERIENCE),
		"deaths": player.get("death", 0),
		"victories": player.get("victory", 0),
		"perfect_hits": player.get("max_damage_output", 0),
	})
	return {"profile": player, "settings": old_settings}
