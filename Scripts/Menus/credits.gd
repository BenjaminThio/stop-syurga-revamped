extends Control
## The credits roll upwards for exactly as long as their music lasts, and start again with it.

const SECTION_SCENE: PackedScene = preload("res://Instances/Menus/credits_section.tscn")
const MUSIC: AudioStream = preload("res://Musics/mus_credits.ogg")
const FADE_TIME: float = 0.5
## Where the roll starts, and how far above the screen it ends.
const START_Y: float = 704.0
const END_MARGIN: float = 64.0
## In seconds. The clock follows the music as soon as they are further apart than this.
const MAX_DRIFT: float = 0.1

const AUTHOR: String = "Benjamin Thio"
const UNDERTALE: String = "Undertale"
## Role -> names. Names with a remark are keys as well.
const SECTIONS: Dictionary[StringName, Array] = {
	&"CREDITS_PROGRAMMING": [AUTHOR],
	&"CREDITS_MECHANICS": [AUTHOR],
	&"CREDITS_BATTLE": [AUTHOR],
	&"CREDITS_ATTACKS": [AUTHOR],
	&"CREDITS_STORY": [AUTHOR],
	&"CREDITS_INTRO": [AUTHOR],
	&"CREDITS_NAMING": [AUTHOR],
	&"CREDITS_MAIN_MENU": [AUTHOR],
	&"CREDITS_SETTINGS": [AUTHOR],
	&"CREDITS_SINGLE_ATTACK": [AUTHOR],
	&"CREDITS_ENCOUNTER": [AUTHOR],
	&"CREDITS_ANIMATION": [AUTHOR],
	&"CREDITS_SHADERS": [AUTHOR],
	&"CREDITS_AUDIO_SYSTEM": [AUTHOR],
	&"CREDITS_AUDIO_LOADER": [AUTHOR],
	&"CREDITS_PHOTOGRAPHS": [AUTHOR],
	&"CREDITS_SPRITES": [AUTHOR, UNDERTALE],
	&"CREDITS_GAME_UI": [AUTHOR],
	&"CREDITS_GLOBAL_DATA": [AUTHOR],
	&"CREDITS_DATABASE": [AUTHOR],
	&"CREDITS_TOOLS": [AUTHOR],
	&"CREDITS_EASTER_EGG": [AUTHOR],
	&"CREDITS_MODELLING": [AUTHOR],
	&"CREDITS_LIGHTING": [AUTHOR],
	&"CREDITS_LEADERBOARD": [AUTHOR],
	&"CREDITS_TRANSLATOR": [AUTHOR],
	&"CREDITS_KINDNESS_SHIELD": ["CREDITS_SHIELD_CODING", "CREDITS_SHIELD_LOGIC"],
	&"CREDITS_SOUNDS": [AUTHOR, UNDERTALE],
	&"CREDITS_MUSIC": [UNDERTALE, "Robin Blend"],
	&"CREDITS_TRAILBLAZER": ["Teh Yi Fan"],
	&"CREDITS_GAME_TEST": [AUTHOR, "Teh Yi Fan"],
	&"CREDITS_REFERENCE": [UNDERTALE],
	&"CREDITS_SPECIAL_THANKS": [
		"CREDITS_THANKS_VILLAIN",
		"CREDITS_THANKS_HERO",
		"CREDITS_THANKS_SUGGESTIONS",
	],
}

## The frame time moves the roll more smoothly than the position reported by the music.
var _time: float = 0.0

@onready var _roll: Control = %Roll
@onready var _sections: Control = %Sections


func _ready() -> void:
	for role: StringName in SECTIONS:
		var section: CreditsSection = SECTION_SCENE.instantiate()
		_sections.add_child(section)
		var names: PackedStringArray = SECTIONS[role]
		section.setup(role, names)
	# "Powered by" has pictures, so it is part of the scene. It comes last.
	_sections.move_child(%PoweredBy, -1)
	Audio.play_music(MUSIC)


func _process(delta: float) -> void:
	_time += delta
	# This also starts the roll again when the music does.
	if Audio.music.playing and absf(Audio.music_time() - _time) > MAX_DRIFT:
		_time = Audio.music_time()
	_roll.position.y = lerpf(START_Y, -_roll.size.y - END_MARGIN, _time / MUSIC.get_length())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"accept") or event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		Audio.play(&"select")
		Audio.stop_music(FADE_TIME)
		Scenes.change(Scenes.MAIN_MENU)
