class_name EncounterWarning
extends EncounterState
## The last chance to turn around.

const CONTINUE: int = 0


func enter(_payload: Variant) -> void:
	await encounter.dialogue_box.say(Lang.lines("ENCOUNTER_WARNING"))
	var answer: int = await encounter.dialogue_box.ask()
	if answer == CONTINUE:
		encounter.dialogue_box.close()
		machine.go(&"Walk")
	else:
		Audio.stop_music(0.5)
		Scenes.change(Scenes.MAIN_MENU)
