class_name LeaveState
extends BattleState
## The battle is over: back to where it started.


func enter(_payload: Variant) -> void:
	var destination: String = Scenes.MAIN_MENU
	if not Session.is_story_mode():
		destination = Scenes.SINGLE_ATTACK
	elif Session.is_walking_to_exit:
		destination = Scenes.ENCOUNTER
	Audio.stop_music(1.0)
	Scenes.change(destination, Scenes.Style.FADE, 1.0)
