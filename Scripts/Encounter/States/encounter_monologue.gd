class_name EncounterMonologue
extends EncounterState
## The villain talks about the past, and starts to eat when he comes to the place they first met.

## The line "Remember this place?" lights up the shop.
const LINES_IN_THE_DARK: int = 5
const LIGHT_UP_TIME: float = 1.0


func enter(_payload: Variant) -> void:
	var lines: PackedStringArray = Lang.lines("ENCOUNTER_MONOLOGUE")
	encounter.dialogue_box.show_speaker()
	await encounter.dialogue_box.say(lines.slice(0, LINES_IN_THE_DARK))
	encounter.snack_table.start()
	create_tween().tween_property(encounter.background, ^"modulate:a", 1.0, LIGHT_UP_TIME)
	await Wait.seconds(self, LIGHT_UP_TIME)
	await encounter.dialogue_box.say(lines.slice(LINES_IN_THE_DARK))
	encounter.dialogue_box.close()
	machine.go(&"Fall")


func exit() -> void:
	encounter.snack_table.stop()
