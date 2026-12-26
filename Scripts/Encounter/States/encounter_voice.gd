class_name EncounterVoice
extends EncounterState
## A voice from the dark says one sentence. The payload is its number.


func enter(payload: Variant) -> void:
	var number: int = payload
	await encounter.dialogue_box.say([Lang.text(StringName("ENCOUNTER_VOICE_%d" % number))])
	encounter.dialogue_box.close()
	machine.go(&"Walk")
