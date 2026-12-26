class_name GameOver
extends Control
## The screen after the soul is broken.

const MUSIC: AudioStream = preload("res://Musics/mus_game_over.ogg")
const MUSIC_PITCH: float = 1.08
const FADE_TIME: float = 1.5
const LAST_PAUSE: float = 3.0

@onready var _title: LocalizedLabel = $Title
@onready var _quote: Typewriter = $Quote


func _ready() -> void:
	hide()


## Await it: returns when the screen has faded out again.
func run() -> void:
	_title.self_modulate.a = 0.0
	_quote.clear()
	show()
	Audio.play_music(MUSIC, 0.0, MUSIC_PITCH)
	await create_tween().tween_property(_title, ^"self_modulate:a", 1.0, FADE_TIME).finished
	await _quote.say([
		Lang.random_line("GAME_OVER_QUOTE"),
		Lang.text(&"GAME_OVER_DETERMINED", {"name": Save.profile.name}),
	])
	_quote.clear()
	Audio.stop_music(LAST_PAUSE + FADE_TIME)
	await Wait.seconds(self, LAST_PAUSE)
	await create_tween().tween_property(_title, ^"self_modulate:a", 0.0, FADE_TIME).finished
