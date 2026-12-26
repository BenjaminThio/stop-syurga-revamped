class_name EncounterWalk
extends EncounterState
## The player walks for as long as the "up" key is held.

## Seconds of walking after which a voice is heard. The last one is a warning.
const VOICE_TIMES: PackedFloat32Array = [5.0, 10.0, 15.0, 19.0]

var _voices_heard: int = 0


func update(_delta: float) -> void:
	var corridor: Corridor = encounter.corridor
	corridor.is_walking = Input.is_action_pressed(&"up")
	if corridor.is_walking:
		encounter.hud.show_distance(corridor.metres_left())
	if corridor.has_arrived():
		machine.go(&"Leave" if Session.is_walking_to_exit else &"Meeting")
	elif not Session.is_walking_to_exit and _is_voice_due():
		_voices_heard += 1
		if _voices_heard < VOICE_TIMES.size():
			machine.go(&"Voice", _voices_heard)
		else:
			machine.go(&"Warning")


func exit() -> void:
	encounter.corridor.is_walking = false


func _is_voice_due() -> bool:
	return _voices_heard < VOICE_TIMES.size() and encounter.corridor.walked_time >= VOICE_TIMES[_voices_heard]
