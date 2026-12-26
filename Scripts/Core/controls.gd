extends Node
## Autoload `Controls`. Key bindings, readable key names, fullscreen and hold-to-quit.

## Emitted after a key has been rebound, so on-screen hints can be refreshed.
signal bindings_changed

const QUIT_HOLD_TIME: float = 1.0
const QUITTING_LABEL_SCENE: PackedScene = preload("res://Instances/Core/quitting_label.tscn")

## Set while the settings menu waits for a new key, so that Esc stops the waiting and not the game.
var is_listening_for_key: bool = false
## What the back button of a phone does. Set by screens that open inside of another scene, and
## cleared when they close. Otherwise the button cancels or leaves the game.
var way_back: Callable

var _quitting_label: Label
var _quit_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 110
	add_child(layer)
	_quitting_label = QUITTING_LABEL_SCENE.instantiate()
	layer.add_child(_quitting_label)
	_quitting_label.hide()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			# Another window receives the release of the key then.
			if is_node_ready():
				_stop_quitting()


func _input(event: InputEvent) -> void:
	if is_listening_for_key:
		return
	if event.is_action_pressed(&"fullscreen"):
		toggle_fullscreen()
	elif event.is_action_pressed(&"quit"):
		_start_quitting()
	elif event.is_action_released(&"quit"):
		_stop_quitting()


## The game's own actions, without Godot's built-in `ui_*` ones.
func actions() -> Array[StringName]:
	return InputMap.get_actions().filter(func(action: StringName) -> bool: return not action.begins_with("ui_"))


## The keys bound to [param action].
func keys(action: StringName) -> Array[InputEventKey]:
	var result: Array[InputEventKey] = []
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			result.append(event)
	return result


## Everything bound to [param action] as text, for example "Z or ENTER".
func describe(action: StringName) -> String:
	if Touch.is_active and Touch.LABELS.has(action):
		return Touch.LABELS[action]
	var names: PackedStringArray = []
	for event: InputEventKey in keys(action):
		names.append(key_name(event))
	return (" %s " % Lang.text(&"UI_OR")).join(names)


## The name printed on the key, for example "A", "SHIFT" or "CTRL+I".
##
## `InputEventKey.as_text()` is meant for the editor: since Godot 4.6 it appends " - Physical".
func key_name(event: InputEventKey) -> String:
	var keycode: int = physical_keycode(event)
	var key: int = keycode & KEY_CODE_MASK
	# On an AZERTY keyboard the key at the QWERTY "A" position is labelled "Q". Keys without a
	# character, such as Shift or Enter, are the same everywhere.
	if key < KEY_SPECIAL and OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		key = DisplayServer.keyboard_get_label_from_physical(key as Key)
	return OS.get_keycode_string((keycode & KEY_MODIFIER_MASK) | key).to_upper()


func physical_keycode(event: InputEventKey) -> int:
	return event.get_physical_keycode_with_modifiers() if event.physical_keycode != KEY_NONE else event.get_keycode_with_modifiers()


func is_key_used(event: InputEventKey) -> bool:
	return actions().any(func(action: StringName) -> bool: return InputMap.action_has_event(action, event))


## Replaces [param old_event] and keeps its position in the list.
func rebind(action: StringName, old_event: InputEventKey, new_event: InputEventKey) -> void:
	var keycodes: Array[int] = []
	for event: InputEventKey in keys(action):
		keycodes.append(physical_keycode(new_event if event == old_event else event))
	_set_keys(action, keycodes)
	bindings_changed.emit()


## Back to the keys from the project settings.
func reset_bindings() -> void:
	InputMap.load_from_project_settings()
	bindings_changed.emit()


## Action name -> physical keycodes, in the form stored in the save file.
func bindings() -> Dictionary:
	var result: Dictionary = {}
	for action: StringName in actions():
		var keycodes: Array[int] = []
		for event: InputEventKey in keys(action):
			keycodes.append(physical_keycode(event))
		result[String(action)] = keycodes
	return result


func apply_bindings(saved: Dictionary) -> void:
	for action: String in saved:
		var keycodes: Array = saved[action]
		if InputMap.has_action(action) and not keycodes.is_empty():
			_set_keys(action, keycodes)
	bindings_changed.emit()


func toggle_fullscreen() -> void:
	var is_fullscreen: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _set_keys(action: StringName, keycodes: Array) -> void:
	InputMap.action_erase_events(action)
	for keycode: int in keycodes:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = (keycode & KEY_CODE_MASK) as Key
		event.ctrl_pressed = keycode & KEY_MASK_CTRL
		event.shift_pressed = keycode & KEY_MASK_SHIFT
		event.alt_pressed = keycode & KEY_MASK_ALT
		event.meta_pressed = keycode & KEY_MASK_META
		InputMap.action_add_event(action, event)


## The back button of Android: cancels, and leaves the game where there is nothing to go back to.
func _go_back() -> void:
	if Scenes.is_changing:
		return
	if way_back.is_valid():
		way_back.call()
		return
	var scene: Node = get_tree().current_scene
	if scene == null or scene.scene_file_path in [Scenes.INTRO, Scenes.LOGO, Scenes.NEW_GAME, Scenes.MAIN_MENU]:
		_quit()
		return
	for is_pressed: bool in [true, false] as Array[bool]:
		var event: InputEventAction = InputEventAction.new()
		event.action = &"cancel"
		event.pressed = is_pressed
		Input.parse_input_event(event)


func _start_quitting() -> void:
	# A web page cannot close itself.
	if OS.has_feature("web"):
		return
	_quitting_label.text = Lang.text(&"UI_QUITTING")
	_quitting_label.self_modulate.a = 0.0
	_quitting_label.show()
	_quit_tween = create_tween()
	_quit_tween.tween_property(_quitting_label, ^"self_modulate:a", 1.0, QUIT_HOLD_TIME) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_quit_tween.parallel().tween_callback(func() -> void: _quitting_label.text += Lang.text(&"UI_FULL_STOP")) \
			.set_delay(QUIT_HOLD_TIME / 2.0)
	_quit_tween.tween_callback(_quit)


func _stop_quitting() -> void:
	if _quit_tween != null:
		_quit_tween.kill()
	_quitting_label.hide()


func _quit() -> void:
	Save.write()
	get_tree().quit()
