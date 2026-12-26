class_name Narrator
extends VBoxContainer
## The text in the box: lines that start with a star.

signal _page_confirmed

var _rows: Array[NarratorRow] = []
var _is_page_complete: bool = false
var _is_hurried: bool = false


func _ready() -> void:
	_rows.assign(get_children())
	set_process_unhandled_input(false)
	clear()


func clear() -> void:
	for row: NarratorRow in _rows:
		row.text.clear()
		row.hide()


## Types a line and returns at once. The player can do something else meanwhile.
func show_idle(line: String) -> void:
	clear()
	_rows[0].show()
	_rows[0].text.type(line)


## Types all lines of a page below each other and returns after the player has confirmed them.
## A page has at most as many lines as this node has rows, which is three.
func tell(page: PackedStringArray) -> void:
	assert(page.size() <= _rows.size(), "There are only %d rows for one page" % _rows.size())
	clear()
	_is_page_complete = false
	_is_hurried = false
	set_process_unhandled_input(true)
	for line_index: int in page.size():
		var row: NarratorRow = _rows[line_index]
		row.show()
		row.text.type(page[line_index])
		if _is_hurried:
			row.text.finish()
		else:
			await row.text.finished
	_is_page_complete = true
	await _page_confirmed
	set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"accept") and _is_page_complete:
		get_viewport().set_input_as_handled()
		_page_confirmed.emit()
	elif event.is_action_pressed(&"cancel") and not _is_page_complete:
		get_viewport().set_input_as_handled()
		_is_hurried = true
		for row: NarratorRow in _rows:
			row.text.finish()
