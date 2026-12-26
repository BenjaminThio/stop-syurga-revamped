class_name EncounterFall
extends EncounterState
## The soul glides into the battle.


func enter(_payload: Variant) -> void:
	Session.has_met_villain = true
	Audio.stop_music()
	await encounter.battle_fall.play()
	# The battle begins with the same picture, so the soul never disappears.
	Scenes.cut(Scenes.BATTLE)
