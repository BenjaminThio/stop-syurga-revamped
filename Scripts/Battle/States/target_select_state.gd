class_name TargetSelectState
extends BattleState
## "* YI FAN": there is only one enemy, but he wants to be asked.

const CURSOR_POSITION: Vector2 = Vector2(240.0, 378.0)


func enter(_payload: Variant) -> void:
	battle.target_line.present(battle.villain, battle.actions.selected == ActionBar.Action.FIGHT)
	battle.soul.point_at(CURSOR_POSITION)


func exit() -> void:
	battle.target_line.hide()


func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"accept"):
		get_viewport().set_input_as_handled()
		Audio.play(&"select")
		machine.go(Battle.FIGHT if battle.actions.selected == ActionBar.Action.FIGHT else Battle.ACT_MENU)
	elif event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		Audio.play(&"squeak")
		machine.go(Battle.ACTION_SELECT)
