class_name NarrationEvent
extends BattleEvent
## A page of text in the box.

var _page: PackedStringArray


func _init(page: PackedStringArray) -> void:
	_page = page


func run(battle: Battle) -> void:
	battle.narrator.show()
	await battle.narrator.tell(_page)
	battle.narrator.clear()
