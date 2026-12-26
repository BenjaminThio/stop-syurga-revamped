class_name MercyMenuState
extends OptionMenuState

const OPTIONS: Array[StringName] = [&"MERCY_SPARE", &"MERCY_FLEE"]


func _init(new_battle: Battle) -> void:
	super(new_battle)
	_columns = 1


func _open(panel: OptionPanel) -> void:
	super(panel)
	if battle.villain.is_spareable:
		panel.tint(0, Color.YELLOW)


func _texts() -> PackedStringArray:
	return _translate(OPTIONS)


func _on_chosen(index: int) -> void:
	if OPTIONS[index] == &"MERCY_FLEE":
		battle.actions.deactivate()
		machine.go(Battle.FLED)
	elif battle.villain.is_spareable:
		_leave_menus()
		machine.go(Battle.SPARED)
	else:
		_leave_menus()
		battle.play(EventSequence.new().narrate_page(Lang.lines("SPARE_REFUSED")))
