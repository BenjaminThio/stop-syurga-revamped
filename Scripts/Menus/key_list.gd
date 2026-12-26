class_name KeyList
extends ScrollContainer
## The controls in the settings menu: choose a key, then press its replacement.

## The player wants to leave the list in this direction.
signal edge_reached(direction: Vector2i)

const ROW_SCENE: PackedScene = preload("res://Instances/Menus/key_row.tscn")
## Pressed together with another key these belong to that key, as in CTRL+I.
const MODIFIERS: Array[Key] = [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]

var _rows: Array[KeyRow] = []
## Which key of the selected action is selected.
var _column: int = 0
var _listening_row: KeyRow
var _listening_button: KeyButton
## A modifier is down and no other key was pressed with it so far.
var _is_lone_modifier: bool = false

@onready var _row_container: VBoxContainer = %Rows
@onready var _reset_option: Label = %Reset
@onready var _menu: ChoiceMenu = %KeyMenu


func _ready() -> void:
	set_process_input(false)
	var options: Array[Label] = []
	for action: StringName in Controls.actions():
		var row: KeyRow = ROW_SCENE.instantiate()
		row.action = action
		_row_container.add_child(row)
		row.key_pressed.connect(_on_key_pressed.bind(row))
		_rows.append(row)
		options.append(row.title)
	_row_container.move_child(_reset_option, -1)
	options.append(_reset_option)
	_menu.set_options(options)
	Controls.bindings_changed.connect(_on_bindings_changed)


func _exit_tree() -> void:
	Controls.is_listening_for_key = false


## Only runs while waiting for a new key. This has to be `_input`: the pressed key can have a
## meaning elsewhere, which it must not have now.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	# A modifier counts when it is released, because it may be the start of a combination.
	var is_modifier: bool = MODIFIERS.has(key.keycode)
	var is_lone_modifier: bool = _is_lone_modifier
	if key.pressed:
		_is_lone_modifier = is_modifier
	if key.echo or key.pressed == is_modifier or (is_modifier and not is_lone_modifier):
		return
	# Normally Esc belongs to "quit". It can only be chosen while no action uses it.
	if key.keycode == KEY_ESCAPE and Controls.is_key_used(key):
		_stop_listening()
	else:
		_try_to_bind(key)


## Moves the selection into the list.
func enter(is_from_below: bool = false) -> void:
	_menu.select(_rows.size() if is_from_below else 0)
	_menu.activate()
	_show_selection()


func leave() -> void:
	if Controls.is_listening_for_key:
		_stop_listening()
	_menu.deactivate()
	_show_selection()


func _try_to_bind(key: InputEventKey) -> void:
	var is_same_key: bool = Controls.physical_keycode(key) == Controls.physical_keycode(_listening_button.event)
	if not is_same_key and Controls.is_key_used(key):
		_listening_button.refuse()
		Audio.play(&"hurt")
		return
	var action: StringName = _listening_row.action
	var old_event: InputEventKey = _listening_button.event
	_stop_listening()
	Audio.play(&"select")
	if not is_same_key:
		Controls.rebind(action, old_event, key)
		Save.write()


func _start_listening(row: KeyRow, button: KeyButton) -> void:
	_listening_row = row
	_listening_button = button
	_is_lone_modifier = false
	button.set_pressed_no_signal(true)
	_set_listening(true)


func _stop_listening() -> void:
	_listening_button.set_pressed_no_signal(false)
	_set_listening(false)


func _set_listening(is_listening: bool) -> void:
	Controls.is_listening_for_key = is_listening
	set_process_input(is_listening)
	for row: KeyRow in _rows:
		for button: KeyButton in row.buttons:
			button.disabled = is_listening and button != _listening_button


func _select_key(direction: int) -> void:
	var last: int = _rows[_menu.index].buttons.size() - 1 if _menu.index < _rows.size() else 0
	var target: int = mini(_column, last) + direction
	if target < 0:
		edge_reached.emit(Vector2i.LEFT)
	elif target <= last:
		_column = target
		Audio.play(&"squeak")
		_show_selection()


func _show_selection() -> void:
	for row_index: int in _rows.size():
		var buttons: Array[KeyButton] = _rows[row_index].buttons
		for column: int in buttons.size():
			var is_selected_column: bool = column == mini(_column, buttons.size() - 1)
			buttons[column].set_selected(_menu.is_active and row_index == _menu.index and is_selected_column)
	if not _menu.is_active:
		return
	if _menu.index < _rows.size():
		ensure_control_visible(_rows[_menu.index])
	else:
		ensure_control_visible(_reset_option)


func _on_key_pressed(button: KeyButton, row: KeyRow) -> void:
	if button == _listening_button and Controls.is_listening_for_key:
		_stop_listening()
	else:
		_start_listening(row, button)


func _on_menu_chosen(index: int) -> void:
	if index < _rows.size():
		var row: KeyRow = _rows[index]
		_start_listening(row, row.buttons[mini(_column, row.buttons.size() - 1)])
	else:
		Controls.reset_bindings()
		Save.write()


func _on_menu_selection_changed(_index: int) -> void:
	_show_selection()


func _on_menu_edge_reached(direction: Vector2i) -> void:
	if direction.x != 0:
		_select_key(direction.x)
	else:
		edge_reached.emit(direction)


func _on_menu_cancelled() -> void:
	edge_reached.emit(Vector2i.LEFT)


func _on_bindings_changed() -> void:
	for row: KeyRow in _rows:
		row.refresh()
	_show_selection()
