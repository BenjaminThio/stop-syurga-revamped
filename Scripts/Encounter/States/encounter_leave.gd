class_name EncounterLeave
extends EncounterState
## Reaching the exit: everything turns white, and the first time the credits follow.

const OPEN_TIME: float = 1.0


func enter(_payload: Variant) -> void:
	Session.is_walking_to_exit = false
	encounter.hud.hide()
	var destination: String = Scenes.MAIN_MENU if Save.profile.seen_credits else Scenes.CREDITS
	Save.profile.seen_credits = true
	Save.write()
	var fade_time: float = Audio.play(&"cymbal")
	Audio.stop_music(fade_time)
	Scenes.change(destination, Scenes.Style.FADE, fade_time, Color.WHITE, OPEN_TIME)
