class_name Item
extends RefCounted
## Something edible.

## Translation key.
var name_key: StringName
var heal: int


func _init(new_name_key: StringName, new_heal: int) -> void:
	name_key = new_name_key
	heal = new_heal


## What the player carries into a battle.
static func starting_items() -> Array[Item]:
	return [
		Item.new(&"ITEM_HOT_DOG", 100),
		Item.new(&"ITEM_SYURGA_FRUIT", 60),
		Item.new(&"ITEM_SYURGA_FRUIT", 60),
		Item.new(&"ITEM_SYURGA_FRUIT", 60),
		Item.new(&"ITEM_BING_CHILLING", 50),
		Item.new(&"ITEM_BING_CHILLING", 50),
		Item.new(&"ITEM_SUPER_RING", 40),
		Item.new(&"ITEM_SUPER_RING", 40),
	]
