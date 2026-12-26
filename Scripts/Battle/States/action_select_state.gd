class_name ActionSelectState
extends BattleState
## The player chooses between fight, act, item and mercy.


func enter(_payload: Variant) -> void:
	battle.soul.point_at(battle.actions.button_position(battle.actions.selected))
	if battle.box.get_rect() != BattleBox.MENU_AREA:
		await battle.box.change_area(BattleBox.MENU_AREA)
	battle.narrator.show()
	battle.narrator.show_idle(Lang.text(&"BATTLE_IDLE_1"))
	battle.actions.chosen.connect(_on_action_chosen)
	battle.actions.activate()


func exit() -> void:
	battle.actions.chosen.disconnect(_on_action_chosen)
	battle.actions.freeze()
	battle.narrator.clear()


func _on_action_chosen(action: ActionBar.Action) -> void:
	match action:
		ActionBar.Action.FIGHT, ActionBar.Action.ACT:
			machine.go(Battle.TARGET_SELECT)
		ActionBar.Action.ITEM:
			if not battle.items.is_empty():
				machine.go(Battle.ITEM_MENU)
		ActionBar.Action.MERCY:
			machine.go(Battle.MERCY_MENU)
