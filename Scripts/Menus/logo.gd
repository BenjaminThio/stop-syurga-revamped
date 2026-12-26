extends Control
## The logo after the intro. Waits for the player, and shows the intro again if nobody is there.

const HINT_DELAY: float = 3.5
const HINT_FADE_TIME: float = 0.5
## Counted from the moment the logo appears.
const BACK_TO_INTRO_DELAY: float = 20.0

var _next_scene: String = Scenes.MAIN_MENU if Save.profile.has_started() else Scenes.NEW_GAME

@onready var _hint: LocalizedLabel = %Hint


func _ready() -> void:
	Audio.stop_music()
	Audio.play(&"intronoise")
	Scenes.prepare(_next_scene)
	_hint.show_text(&"LOGO_HINT", {"keys": Controls.describe(&"accept")})
	_hint.modulate.a = 0.0
	var timeline: Tween = create_tween().set_parallel()
	timeline.tween_property(_hint, ^"modulate:a", 1.0, HINT_FADE_TIME).set_delay(HINT_DELAY)
	timeline.tween_callback(Scenes.change.bind(Scenes.INTRO)).set_delay(BACK_TO_INTRO_DELAY)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"accept"):
		get_viewport().set_input_as_handled()
		Audio.play(&"select")
		Scenes.change(_next_scene)
