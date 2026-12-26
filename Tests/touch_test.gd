extends Node
## Plays with simulated fingers: the direction pad, both buttons, and several of them at once.
##
## godot --headless --path . res://Tests/touch_test.tscn -- shape=844x390
##
## Without `--headless` you can watch. But then do not touch the computer: a key that you press hides the
## controls, and another window in front lets go of them.

const DIRECTIONS: Array[StringName] = [&"up", &"down", &"left", &"right"]

var _failures: PackedStringArray = []
var _checks: int = 0
## Last known place of each finger, in game coordinates.
var _fingers: Dictionary[int, Vector2] = {}
var _clicks: int = 0
var _save_guard: SaveGuard = SaveGuard.new()
var _focus_lost_at: int = 0
var _sends_keys: bool = false
var _shape: String = ""

@onready var _pad: DirectionPad = Touch._pad
@onready var _confirm: TouchButton = Touch._confirm
@onready var _cancel: TouchButton = Touch._cancel


func _ready() -> void:
	_run.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focus_lost_at = Time.get_ticks_msec()
		print("the window has lost the focus after check %d, so the next ones may fail" % _checks)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not _sends_keys:
		print("somebody has pressed a real key after check %d, so the next ones may fail" % _checks)


func _run() -> void:
	get_tree().current_scene = null
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("shape="):
			var shape: String = argument.trim_prefix("shape=")
			get_tree().root.size = Vector2i(shape.get_slice("x", 0).to_int(), shape.get_slice("x", 1).to_int())
	# Losing the focus lets go of all buttons. Wait until no other test opens its window any more.
	while Time.get_ticks_msec() - _focus_lost_at < 3000:
		await get_tree().process_frame
	await _test_appearing()
	# The buttons would start the game in the menu.
	var empty: PackedScene = PackedScene.new()
	var root: Node = Node.new()
	empty.pack(root)
	root.free()
	get_tree().change_scene_to_packed(empty)
	await get_tree().scene_changed
	await _test_directions()
	await _test_trembling()
	await _test_full_turn()
	await _test_sliding_and_leaving()
	await _test_two_fingers()
	await _test_rolling_over_buttons()
	await _test_mouse_stays_away()
	await _test_menu()
	await _test_soul()
	await _test_shield()
	await _test_settings()
	await _test_menus_beside_pad()
	await _test_museum()
	await _test_back_button()
	await _test_every_scene_keeps_its_place()
	await _test_keyboard_returns()
	for failure: String in _failures:
		print("FAILED ", failure)
	print("TOUCH TEST on %s: %d checks, %d failures" % [_shape, _checks, _failures.size()])
	_save_guard.clean_up()
	get_tree().quit(mini(_failures.size(), 1))


func _test_appearing() -> void:
	await _open(Scenes.MAIN_MENU)
	_expect(not Touch.is_active, "no controls on a computer")
	_expect(Touch.area == Rect2(Vector2.ZERO, ScreenFit.GAME_SIZE), "and no additional space")
	await _touch(0, Vector2(576.0, 300.0))
	await _lift(0)
	_expect(Touch.is_active, "the first touch brings them")
	_shape = "a screen of %d x %d" % [Touch.area.size.x, Touch.area.size.y]
	_expect(Touch.area.encloses(Rect2(Vector2.ZERO, ScreenFit.GAME_SIZE)), "the picture is completely visible")
	for target: TouchTarget in [_pad, _confirm, _cancel] as Array[TouchTarget]:
		_expect(Touch.area.encloses(Rect2(target.position - Vector2.ONE * target.radius, Vector2.ONE * target.radius * 2.0)),
				"%s is on the screen" % target.name)
	_expect(_pad.position.x < 576.0 and _confirm.position.x > 576.0 and _cancel.position.x > 576.0, "pad left, buttons right")
	_expect(_confirm.position.distance_to(_cancel.position) >= _confirm.radius * 2.0, "the buttons do not overlap")


func _test_directions() -> void:
	var expected: Dictionary[int, Array] = {
		0: [&"right"], 45: [&"right", &"down"], 90: [&"down"], 135: [&"left", &"down"],
		180: [&"left"], 225: [&"left", &"up"], 270: [&"up"], 315: [&"right", &"up"],
	}
	for middle: int in expected:
		for angle: int in [middle - 22, middle, middle + 22]:
			await _touch(0, _on_pad(angle))
			_expect(_held() == _sorted(expected[middle]), "%d degrees hold %s, not %s" % [angle, expected[middle], _held()])
			await _lift(0)
			_expect(_held().is_empty(), "nothing is held afterwards")
	await _touch(0, _pad.position + Vector2(_pad.radius * 0.17, 0.0))
	_expect(_held().is_empty(), "nothing is held in the middle")
	await _lift(0)
	for angle: int in expected:
		await _touch(0, _on_pad(angle, 0.97))
		_expect(_held() == _sorted(expected[angle]), "the circle reacts up to its edge at %d degrees" % angle)
		await _lift(0)
		await _touch(0, _on_pad(angle, 1.04))
		_expect(_held().is_empty(), "but not outside of it")
		await _lift(0)


## A thumb is never still. Around a border it must not press "up" twice: the soul would jump twice.
func _test_trembling() -> void:
	await _touch(0, _on_pad(0))
	for angle: int in [336, 339, 335, 340, 333]:
		await _drag(0, _on_pad(angle))
		_expect(_held() == [&"right"], "still only right at %d degrees" % angle)
	for angle: int in [330, 339, 334, 341, 330]:
		await _drag(0, _on_pad(angle))
		_expect(_held() == _sorted([&"right", &"up"]), "up is held without a break at %d degrees" % angle)
	await _drag(0, _on_pad(350))
	_expect(_held() == [&"right"], "only right when it is clearly meant")
	await _lift(0)


## A complete turn of the thumb: never empty in between, and always one or two neighbours.
func _test_full_turn() -> void:
	await _touch(0, _on_pad(0))
	var changes: int = 0
	var before: Array[StringName] = _held()
	for angle: int in range(0, 720, 5):
		await _drag(0, _on_pad(angle))
		var now: Array[StringName] = _held()
		_expect(now.size() in [1, 2], "%d degrees hold %s" % [angle, now])
		_expect(not (now.has(&"up") and now.has(&"down")) and not (now.has(&"left") and now.has(&"right")), "never two opposite ones")
		if now != before:
			changes += 1
		before = now
	_expect(changes == 16, "two turns have 16 borders, not %d" % changes)
	await _lift(0)


## One finger walks, another one looks around. The view must follow only the second one.
func _test_museum() -> void:
	await _open(Scenes.EASTER_EGG)
	var head: Node3D = get_tree().current_scene.get_node(^"Player/Head")
	_expect(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "the museum does not capture a mouse")
	await _touch(0, _on_pad(270))
	await _touch(1, Vector2(700.0, 200.0))
	var before: float = head.rotation.y
	for i: int in 5:
		await _drag(0, _on_pad(270.0 + i % 2 * 5.0))
	_expect(is_equal_approx(head.rotation.y, before), "walking does not turn the head")
	# What the web version really sends: `relative` belongs to the other finger.
	await _drag(1, Vector2(710.0, 200.0), Vector2(900.0, 0.0))
	_expect(absf(angle_difference(before, head.rotation.y)) < 0.2, "10 pixels turn it a little: %f" % angle_difference(before, head.rotation.y))
	_expect(not is_equal_approx(head.rotation.y, before), "but they do")
	await _lift(1)
	await _lift(0)


## The back button of Android closes the innermost screen first.
func _test_back_button() -> void:
	await _open(Scenes.MAIN_MENU)
	var leaderboard: LeaderboardPanel = get_tree().current_scene.get_node(^"%Leaderboard")
	get_tree().current_scene.call(&"_open_leaderboard")
	_expect(leaderboard.visible, "the leaderboard is open")
	Controls.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_expect(not leaderboard.visible and not Controls.way_back.is_valid(), "back closes them")
	Session.is_resetting = false
	await _open(Scenes.NEW_GAME)
	var entry: NameEntry = get_tree().current_scene.get_node(^"%NameEntry")
	get_tree().current_scene.call(&"_show_name_entry")
	entry._type("A")
	entry._ask_for_confirmation()
	Controls.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	_expect(entry.visible and not entry._is_confirming, "back returns from the question to the letters")
	Controls.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.1)
	_expect(not entry.visible, "and then to the instructions")


func _test_sliding_and_leaving() -> void:
	await _touch(0, _on_pad(180))
	await _drag(0, _on_pad(225))
	_expect(_held() == _sorted([&"left", &"up"]), "slides from left to left and up")
	await _drag(0, _on_pad(270))
	_expect(_held() == [&"up"], "and on to up")
	await _drag(0, _pad.position + Vector2(0.0, -_pad.radius * 3.0))
	_expect(_held() == [&"up"], "still held outside of the pad")
	await _drag(0, _on_pad(0))
	_expect(_held() == [&"right"], "and follows the finger back into it")
	Touch.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _wait(0.05)
	_expect(_held().is_empty(), "leaving the app lets go of everything")
	await _lift(0)
	_expect(_held().is_empty(), "and the late finger does no harm")


func _test_two_fingers() -> void:
	await _touch(0, _on_pad(315))
	await _touch(1, _confirm.position)
	_expect(_held() == _sorted([&"right", &"up"]) and Input.is_action_pressed(&"accept"), "moves diagonally and shoots")
	await _touch(2, _cancel.position)
	_expect(Input.is_action_pressed(&"accept") and Input.is_action_pressed(&"cancel"), "Z and X together")
	await _lift(1)
	_expect(not Input.is_action_pressed(&"accept") and Input.is_action_pressed(&"cancel"), "only Z is lifted")
	_expect(_held() == _sorted([&"right", &"up"]), "the other thumb is not disturbed")
	await _lift(2)
	await _lift(0)
	_expect(_held().is_empty() and not Input.is_action_pressed(&"cancel"), "all fingers are up")
	await _touch(0, _on_pad(0))
	await _touch(1, _on_pad(180))
	_expect(_held() == [&"left"], "only one finger steers, the newest one")
	await _drag(0, _on_pad(90))
	_expect(_held() == [&"left"], "the first one does not matter any more")
	await _lift(0)
	_expect(_held() == [&"left"], "not even when it is lifted")
	await _lift(1)
	_expect(_held().is_empty(), "nothing stays held")


func _test_rolling_over_buttons() -> void:
	await _touch(0, _confirm.position)
	await _drag(0, _cancel.position)
	_expect(Input.is_action_pressed(&"cancel") and not Input.is_action_pressed(&"accept"), "rolls from Z to X")
	await _lift(0)
	_expect(not Input.is_action_pressed(&"cancel"), "and lets go of X")


## The first finger is also a mouse. It must not click through a button.
func _test_mouse_stays_away() -> void:
	var button: Button = Button.new()
	button.pressed.connect(func() -> void: _clicks += 1)
	button.size = Vector2(200.0, 200.0)
	get_tree().root.add_child(button)
	button.position = _confirm.position - Vector2(100.0, 100.0)
	await _tap(_confirm.position)
	_expect(_clicks == 0, "nothing below Z is clicked")
	button.position = Vector2(500.0, 200.0)
	await _tap(Vector2(600.0, 300.0))
	_expect(_clicks == 1, "everything else can be tapped")
	button.queue_free()


func _test_menu() -> void:
	await _open(Scenes.MAIN_MENU)
	var menu: ChoiceMenu = get_tree().current_scene.get_node(^"%Menu")
	var before: int = menu.index
	await _tap(_on_pad(75))
	_expect(menu.index == before + 1, "one tap moves the selection once")
	await _tap(_on_pad(285))
	_expect(menu.index == before, "and back")
	var steps: Array[int] = [0]
	menu.edge_reached.connect(func(_direction: Vector2i) -> void: steps[0] += 1)
	menu.selection_changed.connect(func(_index: int) -> void: steps[0] += 1)
	await _touch(0, _on_pad(60))
	_expect(_held() == _sorted([&"right", &"down"]), "a slanted tap holds both directions in a menu, too")
	_expect(menu.index == before + 1 and steps[0] == 1, "but it is one step, not %d" % steps[0])
	await _drag(0, _on_pad(0))
	_expect(steps[0] == 2 and menu.index == before + 1, "sliding on to the right is the next one")
	await _lift(0)
	_expect(steps[0] == 2, "lifting is none")
	await _touch(0, _on_pad(30))
	await _drag(0, _on_pad(90))
	_expect(steps[0] == 4 and menu.index == before + 2, "the same from right to down: %d" % steps[0])
	await _lift(0)
	await _tap(_on_pad(60))
	_expect(steps[0] == 5, "and every tap is one step")
	await _open(Scenes.SINGLE_ATTACK)
	var screen: Node = get_tree().current_scene
	var list: ChoiceMenu = screen.get_node(^"%Menu")
	await _tap(_on_pad(180))
	_expect(not list.is_active, "the list of attacks is left to the side")
	var stop: int = screen.get(&"_stop")
	await _tap(_on_pad(60))
	await _tap(_on_pad(240))
	var stop_now: int = screen.get(&"_stop")
	_expect(stop_now == stop and not list.is_active, "a tap that means up or down does not leave the place")


func _test_soul() -> void:
	await _start_attack(AttackCatalog.count() - 2)
	var soul: Soul = (get_tree().current_scene as Battle).soul
	var start: Vector2 = soul.position
	await _touch(0, _on_pad(225))
	await _wait(0.1)
	await _lift(0)
	var way: Vector2 = soul.position - start
	_expect(way.x < -5.0 and way.y < -5.0, "up and left at once: %s" % way)
	start = soul.position
	await _wait(0.1)
	_expect(soul.position == start, "stops when the finger is lifted")


func _test_shield() -> void:
	await _start_attack(1)
	var soul: Soul = (get_tree().current_scene as Battle).soul
	_expect(soul.form == Soul.Form.KINDNESS, "the soul has a shield")
	await _touch(0, _on_pad(300))
	_expect(soul.shield.facing == Vector2.UP, "a tap between up and right turns the shield to the nearer one")
	await _drag(0, _on_pad(330))
	await _drag(0, _on_pad(0))
	_expect(soul.shield.facing == Vector2.RIGHT, "it follows a sliding thumb")
	await _drag(0, _on_pad(45))
	_expect(soul.shield.facing == Vector2.DOWN, "also to the newest direction")
	await _drag(0, _on_pad(0))
	_expect(soul.shield.facing == Vector2.RIGHT, "and back")
	await _lift(0)
	_expect(soul.shield.facing == Vector2.RIGHT, "and stays when the finger is lifted")
	var slanted: Dictionary[int, Vector2] = {
		300: Vector2.UP, 330: Vector2.RIGHT, 30: Vector2.RIGHT, 60: Vector2.DOWN,
		120: Vector2.DOWN, 150: Vector2.LEFT, 210: Vector2.LEFT, 240: Vector2.UP,
	}
	for angle: int in slanted:
		await _tap(_on_pad(angle))
		_expect(soul.shield.facing == slanted[angle], "a tap at %d degrees also counts after it: %s" % [angle, soul.shield.facing])
	await _touch(0, _on_pad(0))
	await _drag(0, _on_pad(315))
	await _drag(0, _pad.position)
	_expect(soul.shield.facing == Vector2.UP, "sliding into the middle changes nothing")
	await _lift(0)


func _test_settings() -> void:
	await _open(Scenes.SETTINGS)
	var menu: ChoiceMenu = get_tree().current_scene.get_node(^"%Menu")
	_expect(not (get_tree().current_scene.get_node(^"%KeyList") as Control).visible, "no list of keys on a phone")
	for i: int in 12:
		await _tap(_on_pad(90))
		_expect(menu.is_active, "the selection stays in the visible menu")
	_expect(not Controls.is_listening_for_key, "and nothing waits for a key")


## Whatever a scene draws at (0, 0) has to be at the corner of the picture.
## The pad must not lie over the words, whatever the shape of the screen.
func _test_menus_beside_pad() -> void:
	for path: String in [Scenes.MAIN_MENU, Scenes.SETTINGS] as Array[String]:
		await _open(path)
		var mover: BesidePad = get_tree().current_scene.get_node("BesidePad")
		var controls: Array[Control] = [mover.covered]
		controls.append_array(mover.companions)
		var places: Array[float] = []
		for control: Control in controls:
			places.append(control.position.x)
		var shift: float = mover._shift
		_expect(shift == 0.0 or is_equal_approx(places[0], Touch.covered_left() + BesidePad.GAP), "%s moves only as far as needed" % path)
		_expect(places[0] > Touch.covered_left(), "%s is not covered: %s, pad until %s" % [path, places[0], Touch.covered_left()])
		_expect(places[0] < 340.0, "%s stays in the left half: %s" % [path, places[0]])
		Touch._set_active(false)
		for index: int in controls.size():
			_expect(is_equal_approx(controls[index].position.x, places[index] - shift), "%s goes back" % controls[index].name)
		Touch._set_active(true)
		for index: int in controls.size():
			_expect(is_equal_approx(controls[index].position.x, places[index]), "%s moves again" % controls[index].name)


func _test_every_scene_keeps_its_place() -> void:
	var folder: PackedStringArray = DirAccess.get_files_at("res://Scenes")
	for file: String in folder:
		if not file.ends_with(".tscn") or file == "boot.tscn":
			continue
		await _open("res://Scenes/" + file)
		var root: Control = get_tree().current_scene as Control
		if root != null:
			_expect(root.get_global_rect() == Rect2(Vector2.ZERO, ScreenFit.GAME_SIZE), "%s fills the picture: %s" % [file, root.get_global_rect()])
		_expect(get_viewport().canvas_transform.origin.is_zero_approx(), "%s has no moved camera" % file)
		_expect((_pad.get_parent() as CanvasLayer).visible, "%s has the controls" % file)


func _test_keyboard_returns() -> void:
	_sends_keys = true
	await _touch(0, _on_pad(0))
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_VOLUMEUP
	key.keycode = KEY_VOLUMEUP
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(0.05)
	_expect(Touch.is_active, "the volume keys of a phone change nothing")
	key = InputEventKey.new()
	key.physical_keycode = KEY_Z
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(0.05)
	_expect(not Touch.is_active and _held().is_empty(), "a key of the game hides the controls")
	await _lift(0)
	_expect(not Touch.is_active, "and lifting a finger does not bring them back")
	_expect(Touch.area == Rect2(Vector2.ZERO, ScreenFit.GAME_SIZE), "and the additional space")
	_expect(get_tree().root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP, "the window is as before")


func _start_attack(attack: int) -> void:
	Session.single_attack = attack
	await _open(Scenes.BATTLE)
	var battle: Battle = get_tree().current_scene as Battle
	battle.soul.health.raise_maximum(9000)
	battle.soul.health.heal(9000)
	(battle.get_node(^"States") as StateMachine).go(Battle.ENEMY_TURN)
	var time_left: float = 5.0
	while not battle.soul.is_in_control and time_left > 0.0:
		await get_tree().process_frame
		time_left -= get_process_delta_time()
	_expect(time_left > 0.0, "the attack starts")
	Session.single_attack = Session.STORY_MODE


func _open(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await get_tree().scene_changed
	await _wait(0.1)


func _on_pad(degrees: float, distance: float = 0.7) -> Vector2:
	return _pad.position + Vector2.from_angle(deg_to_rad(degrees)) * _pad.radius * distance


func _held() -> Array[StringName]:
	return DIRECTIONS.filter(func(action: StringName) -> bool: return Input.is_action_pressed(action))


func _sorted(directions: Array) -> Array[StringName]:
	return DIRECTIONS.filter(func(action: StringName) -> bool: return directions.has(action))


func _tap(place: Vector2) -> void:
	await _touch(0, place)
	await _lift(0)


func _touch(finger: int, place: Vector2) -> void:
	await _send_touch(finger, place, true)


func _lift(finger: int) -> void:
	await _send_touch(finger, _fingers[finger], false)


func _send_touch(finger: int, place: Vector2, is_pressed: bool) -> void:
	_fingers[finger] = place
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.index = finger
	touch.position = _to_window(place)
	touch.pressed = is_pressed
	Input.parse_input_event(touch)
	await _wait(0.03)


func _drag(finger: int, place: Vector2, wrong_relative: Vector2 = Vector2.ZERO) -> void:
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.index = finger
	drag.position = _to_window(place)
	drag.relative = drag.position - _to_window(_fingers[finger]) + wrong_relative
	_fingers[finger] = place
	Input.parse_input_event(drag)
	await _wait(0.03)


func _to_window(place: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * place


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _expect(is_true: bool, what: String) -> void:
	_checks += 1
	if not is_true:
		_failures.append(what)
