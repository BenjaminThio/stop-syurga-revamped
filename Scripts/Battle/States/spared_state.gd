class_name SparedState
extends BattleState

const PAUSE: float = 2.0


func enter(_payload: Variant) -> void:
	Audio.stop_music()
	battle.villain.spare()
	await Wait.seconds(self, PAUSE)
	machine.go(Battle.LEAVE)
