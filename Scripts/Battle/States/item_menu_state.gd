class_name ItemMenuState
extends OptionMenuState
## Four items on a page. Walking past the side turns the page.

const PAGE_SIZE: int = 4

var _page: int = 0


func enter(payload: Variant) -> void:
	_page = 0
	super(payload)
	battle.option_panel.menu.edge_reached.connect(_on_edge_reached)


func exit() -> void:
	super()
	battle.option_panel.menu.edge_reached.disconnect(_on_edge_reached)


func _open(panel: OptionPanel) -> void:
	super(panel)
	panel.show_page_number(_page + 1)


func _texts() -> PackedStringArray:
	var result: PackedStringArray = []
	for item: Item in battle.items.slice(_page * PAGE_SIZE, (_page + 1) * PAGE_SIZE):
		result.append(Lang.text(item.name_key))
	return result


func _on_edge_reached(direction: Vector2i) -> void:
	var page_count: int = ceili(battle.items.size() / float(PAGE_SIZE))
	if direction.x == 0:
		return
	var menu: ChoiceMenu = battle.option_panel.menu
	var row: int = floori(menu.index / float(_columns))
	_page = posmod(_page + direction.x, page_count)
	_open(battle.option_panel)
	menu.select(row * _columns + (0 if direction.x > 0 else _columns - 1))
	Audio.play(&"squeak")


func _on_chosen(index: int) -> void:
	var item_index: int = _page * PAGE_SIZE + index
	var item: Item = battle.items[item_index]
	# Practice does not use anything up.
	if Session.is_story_mode():
		battle.items.remove_at(item_index)
	battle.soul.health.heal(item.heal)
	Audio.play(&"heal")
	var is_full: bool = battle.soul.health.is_full()
	_leave_menus()
	battle.play(EventSequence.new().narrate_page([
		Lang.text(&"ITEM_EATEN", {"item": Lang.text(item.name_key)}),
		Lang.text(&"ITEM_MAXED") if is_full else Lang.text(&"ITEM_RECOVERED", {"value": item.heal}),
	]))
