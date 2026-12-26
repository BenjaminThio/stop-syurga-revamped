class_name OptionPanel
extends Control
## Shows the options of an [OptionMenuState] in the box.

@onready var menu: ChoiceMenu = $Menu
@onready var _grid: GridContainer = $Grid
@onready var _page_number: LocalizedLabel = $PageNumber


func _ready() -> void:
	hide()


func open(texts: PackedStringArray, columns: int) -> void:
	_page_number.hide()
	_grid.columns = columns
	menu.columns = columns
	var starred: PackedStringArray = []
	for text: String in texts:
		starred.append("* " + text)
	show()
	menu.build(starred)
	menu.activate()


func close() -> void:
	menu.freeze()
	hide()


func show_page_number(page: int) -> void:
	_page_number.show_text(&"ITEM_PAGE", {"page": page})
	_page_number.show()


func tint(index: int, color: Color) -> void:
	menu.options[index].self_modulate = color
