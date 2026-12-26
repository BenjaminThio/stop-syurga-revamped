@abstract
class_name EncounterState
extends State
## A part of the encounter. All of them direct the same scene.

var encounter: Encounter


func _init(new_encounter: Encounter) -> void:
	encounter = new_encounter
