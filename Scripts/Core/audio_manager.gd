extends Node
## Autoload `Audio`. Plays sound effects from a fixed pool of players, and the music.
##
## Creating an AudioStreamPlayer for every sound allocates memory and touches the scene tree in the
## middle of the action. A pool does neither. All sounds are preloaded with the script, so playing
## one never reads from disk.

const MASTER_BUS: StringName = &"Master"
const MUSIC_BUS: StringName = &"bgm"
const SOUND_BUS: StringName = &"sfx"
const ECHO_BUS: StringName = &"sfx_echo"

const VOICES: int = 24
## The volume slider covers this range. At 0 the bus is muted.
const LOWEST_VOLUME_DB: float = -55.0
## Longest believable gap between two mixes, in seconds. While the audio is suspended (a browser that
## waits for the first key press, a hidden tab) the time since the last mix keeps growing.
const LONGEST_MIX_GAP: float = 0.1

const SOUNDS: Dictionary[StringName, AudioStream] = {
	&"arrow": preload("res://Sounds/snd_arrow.wav"),
	&"battlefall": preload("res://Sounds/snd_battlefall.wav"),
	&"bell": preload("res://Sounds/snd_bell.wav"),
	&"blink": preload("res://Sounds/snd_blink.wav"),
	&"bomb": preload("res://Sounds/snd_bomb.wav"),
	&"burst": preload("res://Sounds/snd_burst.wav"),
	&"create": preload("res://Sounds/snd_create.wav"),
	&"cymbal": preload("res://Sounds/snd_cymbal.ogg"),
	&"damage": preload("res://Sounds/snd_damage.wav"),
	&"encounter": preload("res://Sounds/snd_encounter.wav"),
	&"escape": preload("res://Sounds/snd_escape.wav"),
	&"flashlight_off": preload("res://Sounds/snd_flashlight_off.wav"),
	&"flashlight_on": preload("res://Sounds/snd_flashlight_on.wav"),
	&"harpnoise": preload("res://Sounds/snd_harpnoise.wav"),
	&"heal": preload("res://Sounds/snd_heal.wav"),
	&"heart_shatter": preload("res://Sounds/snd_heart_shatter.wav"),
	&"heart_split": preload("res://Sounds/snd_heart_split.wav"),
	&"hurt": preload("res://Sounds/snd_hurt.wav"),
	&"hurtfen": preload("res://Sounds/snd_hurtfen.wav"),
	&"intronoise": preload("res://Sounds/snd_intronoise.ogg"),
	&"levelup": preload("res://Sounds/snd_levelup.wav"),
	&"prebomb": preload("res://Sounds/snd_prebomb.wav"),
	&"rotate": preload("res://Sounds/snd_rotate.wav"),
	&"select": preload("res://Sounds/snd_select.wav"),
	&"shield_activated": preload("res://Sounds/snd_shield_activated.wav"),
	&"shoot": preload("res://Sounds/snd_shoot.wav"),
	&"slay": preload("res://Sounds/snd_slay.wav"),
	&"slidewhist": preload("res://Sounds/snd_slidewhist.wav"),
	&"spearappear": preload("res://Sounds/snd_spearappear.wav"),
	&"spearrise": preload("res://Sounds/snd_spearrise.wav"),
	&"squeak": preload("res://Sounds/snd_squeak.wav"),
	&"txt_asgore": preload("res://Sounds/snd_txt_asgore.wav"),
	&"txt_typing": preload("res://Sounds/snd_txt_typing.wav"),
	&"txt_unknown": preload("res://Sounds/snd_txt_unknown.ogg"),
	&"txt_yifan": preload("res://Sounds/snd_txt_yifan.ogg"),
	&"vaporized": preload("res://Sounds/snd_vaporized.wav"),
}

var music: AudioStreamPlayer

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in VOICES:
		_players.append(_create_player(SOUND_BUS))
	music = _create_player(MUSIC_BUS)
	# On the web short sounds are handed to the browser as samples, which has the lowest latency.
	# Samples cannot report their position reliably, so the music is always streamed.
	music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	if OS.has_feature("web"):
		add_child(WebTabGuard.new())


## Decodes every sound for the browser ahead of time. Does nothing on other platforms.
func prepare_samples() -> void:
	if OS.has_feature("web"):
		for stream: AudioStream in SOUNDS.values():
			AudioServer.register_stream_as_sample(stream)


## Plays a sound effect and returns its length in seconds.
func play(sound: StringName, pitch: float = 1.0, volume_db: float = 0.0, bus: StringName = SOUND_BUS) -> float:
	var stream: AudioStream = SOUNDS[sound]
	var player: AudioStreamPlayer = _take_player()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.bus = bus
	# Browser samples skip the effects of a bus, so the echo needs a real stream.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM if bus == ECHO_BUS else AudioServer.PLAYBACK_TYPE_DEFAULT
	player.play()
	return stream.get_length() / pitch


## Starts [param stream]. If it is already playing it simply continues.
func play_music(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, fade_in: float = 0.0) -> void:
	_stop_music_tween()
	music.pitch_scale = pitch
	if music.stream != stream or not music.playing:
		music.stream = stream
		music.volume_db = LOWEST_VOLUME_DB if fade_in > 0.0 else volume_db
		music.play()
	if fade_in > 0.0:
		_music_tween = create_tween()
		_music_tween.tween_property(music, ^"volume_db", volume_db, fade_in).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	else:
		music.volume_db = volume_db


func stop_music(fade_out: float = 0.0) -> void:
	_stop_music_tween()
	if fade_out <= 0.0 or not music.playing:
		music.stop()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(music, ^"volume_db", LOWEST_VOLUME_DB, fade_out).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_music_tween.tween_callback(music.stop)


## What the player is hearing right now, in seconds. `get_playback_position()` alone only changes
## when the audio thread mixes a new chunk, so it moves in steps.
func music_time() -> float:
	if not music.playing:
		return 0.0
	var time_since_mix: float = minf(AudioServer.get_time_since_last_mix(), LONGEST_MIX_GAP)
	return maxf(0.0, music.get_playback_position() + time_since_mix - AudioServer.get_output_latency())


func apply_volumes(settings: GameSettings) -> void:
	set_bus_volume(MASTER_BUS, settings.master_volume)
	set_bus_volume(MUSIC_BUS, settings.bgm_volume)
	set_bus_volume(SOUND_BUS, settings.sfx_volume)


## [param fraction] goes from 0 (silent) to 1 (full volume).
func set_bus_volume(bus: StringName, fraction: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(bus_index, lerpf(LOWEST_VOLUME_DB, 0.0, fraction))
	AudioServer.set_bus_mute(bus_index, is_zero_approx(fraction))


func _create_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


## The next free player, or the one that has been playing for the longest time.
func _take_player() -> AudioStreamPlayer:
	for offset: int in VOICES:
		var candidate: int = (_next_player + offset) % VOICES
		if not _players[candidate].playing:
			_next_player = (candidate + 1) % VOICES
			return _players[candidate]
	var oldest: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % VOICES
	return oldest


func _stop_music_tween() -> void:
	if _music_tween != null:
		_music_tween.kill()
