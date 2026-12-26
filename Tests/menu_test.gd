extends Node
## Checks menus, settings, saving and scene changes with simulated keys.
##
## godot --headless --path . res://Tests/menu_test.tscn

var _failures: PackedStringArray = []
var _checks: int = 0
var _save_guard: SaveGuard = SaveGuard.new()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	Save.profile.name = "TEST"
	await _test_quitting()
	await _test_leaving_while_opening()
	await _test_leaving_settings_early()
	await _test_key_list()
	await _test_secret()
	_test_damaged_save()
	Controls.reset_bindings()
	for failure: String in _failures:
		print("FAILED ", failure)
	print("MENU TEST: %d checks, %d failures" % [_checks, _failures.size()])
	_save_guard.clean_up()
	get_tree().quit(mini(_failures.size(), 1))


## The window loses the focus while Esc is down, so the release of the key never arrives.
func _test_quitting() -> void:
	await _open(Scenes.MAIN_MENU)
	_send_key(KEY_ESCAPE, true)
	await _wait(0.3)
	_expect(Controls._quitting_label.visible, "holding Esc starts the countdown")
	Controls.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _wait(0.1)
	_expect(not Controls._quitting_label.visible and not Controls._quit_tween.is_valid(), "losing the focus stops it")
	_send_key(KEY_ESCAPE, false)


func _test_leaving_while_opening() -> void:
	await _open(Scenes.MAIN_MENU)
	Scenes.change(Scenes.CREDITS)
	while Scenes.is_changing:
		await get_tree().process_frame
	await _wait(0.2)
	var before: float = _progress()
	_expect(before > 0.1 and before < 0.95, "the screen is half open: %f" % before)
	Scenes.change(Scenes.MAIN_MENU)
	_expect(is_equal_approx(_progress(), before), "it closes from there: %f, before %f" % [_progress(), before])
	await _wait_for_scene(Scenes.MAIN_MENU)


func _test_leaving_settings_early() -> void:
	Audio.stop_music()
	Session.return_scene = Scenes.CREDITS
	Scenes.change(Scenes.SETTINGS, Scenes.Style.CURTAIN)
	await _wait_for_scene(Scenes.SETTINGS)
	await _wait(1.2)
	var settings_music: Array[AudioStream] = []
	var watch: Callable = func() -> void:
		if Audio.music.playing and get_tree().current_scene != null and get_tree().current_scene.scene_file_path == Scenes.SETTINGS:
			settings_music.append(Audio.music.stream)
	get_tree().process_frame.connect(watch)
	await _press(&"accept")
	await _wait_for_scene(Scenes.CREDITS)
	get_tree().process_frame.disconnect(watch)
	_expect(settings_music.is_empty(), "no music starts behind the closing curtain")
	Session.return_scene = Scenes.MAIN_MENU


func _test_key_list() -> void:
	await _open(Scenes.SETTINGS)
	var list: KeyList = get_tree().current_scene.get_node(^"%KeyList")
	var row: KeyRow = null
	for candidate: KeyRow in list._rows:
		if candidate.action == &"flashlight":
			row = candidate
	var before: Dictionary = Controls.bindings()
	list._start_listening(row, row.buttons[0])
	# CTRL+I belongs to the cheat already.
	await _type([[KEY_CTRL, true], [KEY_I, true], [KEY_I, false], [KEY_CTRL, false]], true)
	_expect(Controls.is_listening_for_key, "a refused combination keeps waiting")
	_expect(Controls.bindings() == before, "and the released CTRL is not taken for an answer")
	await _type([[KEY_ESCAPE, true], [KEY_ESCAPE, false]])
	_expect(not Controls.is_listening_for_key and Controls.bindings() == before, "Esc stops the waiting")
	list._start_listening(row, row.buttons[0])
	await _type([[KEY_CTRL, true], [KEY_CTRL, false]])
	_expect(Controls.bindings() != before, "CTRL alone can be chosen")
	Controls.reset_bindings()
	await _wait(0.1)
	for candidate: KeyRow in list._rows:
		if candidate.action == &"quit":
			row = candidate
	list._start_listening(row, row.buttons[0])
	await _type([[KEY_Q, true], [KEY_Q, false]])
	list._start_listening(row, row.buttons[0])
	await _type([[KEY_ESCAPE, true], [KEY_ESCAPE, false]])
	_expect(Controls.bindings() == before, "Esc can be chosen again when nothing uses it")
	Controls.reset_bindings()


func _test_secret() -> void:
	await _open(Scenes.SINGLE_ATTACK)
	var screen: Node = get_tree().current_scene
	var menu: ChoiceMenu = screen.get_node(^"%Menu")
	for form: Soul.Form in [Soul.Form.DETERMINATION, Soul.Form.INTEGRITY, Soul.Form.KINDNESS, Soul.Form.PERSEVERANCE, Soul.Form.JUSTICE] as Array[Soul.Form]:
		for attack: int in AttackCatalog.count():
			if AttackCatalog.at(attack).soul_form == form:
				menu.select(attack)
				break
		await _press(&"left")
		if form != Soul.Form.JUSTICE:
			await _press(&"right")
	await _press(&"accept")
	var has_heart: bool = false
	while Scenes.is_changing:
		has_heart = has_heart or Scenes._heart.visible
		await get_tree().process_frame
	_expect(has_heart, "a heart beats while the museum loads for the first time")
	_expect(not Scenes._heart.visible, "and is gone when it opens")
	await _wait_for_scene(Scenes.EASTER_EGG)
	_expect(get_tree().current_scene.scene_file_path == Scenes.EASTER_EGG, "the secret opens the museum")


func _test_damaged_save() -> void:
	Save.write()
	var good: PackedByteArray = FileAccess.get_file_as_bytes(Save.save_path)
	_expect(not Save._read(Save.save_path, false).is_empty(), "a save can be read back")
	var path: String = "user://damaged.tmp"
	for size: int in [0, 5, good.size() - 100] as Array[int]:
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		file.store_buffer(good.slice(0, size))
		file.close()
		_expect(Save._read(path, false).is_empty(), "%d of %d bytes are recognized as damaged" % [size, good.size()])
	DirAccess.remove_absolute(path)


func _progress() -> float:
	return Scenes._material.get_shader_parameter(&"progress")


func _open(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	await _wait(0.1)


func _wait_for_scene(path: String) -> void:
	var time_left: float = 10.0
	while time_left > 0.0 and (Scenes.is_changing or get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path):
		await get_tree().process_frame
		time_left -= get_process_delta_time()
	_expect(time_left > 0.0, "arrives in " + path)


## [param keys]: pairs of a key and whether it goes down.
func _type(keys: Array[Array], has_ctrl: bool = false) -> void:
	for step: Array in keys:
		var key: Key = step[0]
		var is_pressed: bool = step[1]
		_send_key(key, is_pressed, has_ctrl and key != KEY_CTRL)
		await _wait(0.05)


func _send_key(key: Key, is_pressed: bool, has_ctrl: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = is_pressed
	event.ctrl_pressed = has_ctrl
	Input.parse_input_event(event)


func _press(action: StringName) -> void:
	for is_pressed: bool in [true, false] as Array[bool]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await _wait(0.05)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _expect(is_true: bool, what: String) -> void:
	_checks += 1
	if not is_true:
		_failures.append(what)
