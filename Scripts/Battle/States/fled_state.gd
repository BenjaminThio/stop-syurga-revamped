class_name FledState
extends BattleState
## The soul grows legs and runs away.

const LEGS_DOWN_Y: float = 4.0
const GHOST_PAUSE: float = 0.5
const FIRST_STEP_TIME: float = 0.2
const EXIT_X: float = -20.0


func enter(_payload: Variant) -> void:
	var soul: Soul = battle.soul
	battle.target_line.hide()
	battle.narrator.show()
	battle.narrator.show_idle(Lang.random_line("FLEE"))
	if soul.form == Soul.Form.JUSTICE:
		soul.turn(0.0)
		await Wait.seconds(self, Audio.play(&"rotate"))
		soul.show_ghost()
		Audio.play(&"create")
		await Wait.seconds(self, GHOST_PAUSE)
	soul.legs.self_modulate = soul.color()
	soul.legs.show()
	var legs_tween: Tween = create_tween()
	legs_tween.tween_property(soul.legs, ^"offset:y", LEGS_DOWN_Y, Audio.play(&"slidewhist"))
	await legs_tween.finished
	soul.legs.play(&"flee")
	await Wait.seconds(self, FIRST_STEP_TIME)
	var run_tween: Tween = create_tween()
	run_tween.tween_property(soul, ^"position:x", EXIT_X, Audio.play(&"escape"))
	await run_tween.finished
	machine.go(Battle.LEAVE)
