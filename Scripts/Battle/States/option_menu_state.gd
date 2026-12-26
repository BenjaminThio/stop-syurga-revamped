@abstract
class_name OptionMenuState
extends BattleState
## A menu inside of the box. Subclasses say what is on it and what the options do.

var _cancel_state: StringName = Battle.ACTION_SELECT
var _columns: int = 2


func enter(_payload: Variant) -> void:
	# The soul may still be on its way to a button. From now on the menu moves it.
	battle.soul.teleport(battle.soul.position)
	var panel: OptionPanel = battle.option_panel
	panel.menu.chosen.connect(_on_chosen)
	panel.menu.cancelled.connect(_on_cancelled)
	_open(panel)


func exit() -> void:
	var panel: OptionPanel = battle.option_panel
	panel.menu.chosen.disconnect(_on_chosen)
	panel.menu.cancelled.disconnect(_on_cancelled)
	panel.close()


func _open(panel: OptionPanel) -> void:
	panel.open(_texts(), _columns)


@abstract func _texts() -> PackedStringArray


@abstract func _on_chosen(index: int) -> void


## The decision is made: the soul and the lit button disappear.
func _leave_menus() -> void:
	battle.soul.hide()
	battle.actions.deactivate()


func _translate(keys: Array[StringName]) -> PackedStringArray:
	var result: PackedStringArray = []
	for key: StringName in keys:
		result.append(Lang.text(key))
	return result


func _on_cancelled() -> void:
	Audio.play(&"squeak")
	machine.go(_cancel_state)
