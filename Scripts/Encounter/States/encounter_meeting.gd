class_name EncounterMeeting
extends EncounterState
## The light goes out, and then the villain shows himself.

const MUSIC: AudioStream = preload("res://Musics/mus_encounter.ogg")
const SILENCE_TIME: float = 0.5


func enter(_payload: Variant) -> void:
	encounter.hud.hide()
	encounter.corridor.light.disable()
	await Wait.seconds(self, SILENCE_TIME)
	Audio.play_music(MUSIC)
	await encounter.corridor.reveal_villain()
	machine.go(&"Monologue")
