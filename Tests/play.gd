extends Node
## Plays a scene with simulated key presses. For screenshots and automated tests.
##
## godot --path . res://Tests/play.tscn -- scene=res://Scenes/main_menu.tscn out=C:/tmp steps=wait:1,press:down,shot:menu
##
## Steps are separated by commas, or by semicolons if there is one: `wait:SECONDS`, `press:ACTION` (tap), `hold:ACTION`, `release:ACTION`, `shot:NAME`,
## `touch:FINGER X Y`, `drag:FINGER X Y`, `lift:FINGER` (the first touch switches the touch controls on),
## `players:NUMBER RANK` (a pretended online ranking, in which the player has this place; 0 means none),
## `eval:EXPRESSION` (evaluated on the current scene, printed), `speed:TIME_SCALE`, `scene:PATH`,
## `frames:TITLE` (prints average and worst frame time since the last `frames`),
## `set:AUTOLOAD.PROPERTY=VALUE`, for example `set:Session.single_attack=3`.

const TAP_TIME: float = 0.05

var _out: String = "user://"
var _save_guard: SaveGuard = SaveGuard.new()
var _last_frame: int = 0
var _fingers: Dictionary[int, Vector2] = {}
var _frame_times: PackedFloat32Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_parent() == get_tree().root and get_tree().current_scene != self:
		return
	var arguments: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		arguments[argument.get_slice("=", 0)] = argument.substr(argument.find("=") + 1)
	_out = arguments.get("out", _out)
	# Reading the real ranking does no harm. Writing stays impossible.
	Leaderboard.client.url = LeaderboardConfig.URL
	_run.call_deferred(arguments)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _last_frame > 0:
		_frame_times.append((now - _last_frame) / 1000.0)
	_last_frame = now


func _run(arguments: Dictionary[String, String]) -> void:
	var tree: SceneTree = get_tree()
	# Step out of the way: the played scene has to be the current scene.
	tree.current_scene = null
	tree.change_scene_to_file(arguments["scene"])
	await tree.process_frame
	await tree.process_frame
	var steps: String = arguments.get("steps", "wait:1,shot:shot")
	for step: String in steps.split(";" if steps.contains(";") else ","):
		await _perform(step.get_slice(":", 0), step.substr(step.find(":") + 1))
	print("PLAY DONE in scene ", tree.current_scene.scene_file_path if tree.current_scene != null else "none")
	_save_guard.clean_up()
	tree.quit()


func _perform(command: String, value: String) -> void:
	match command:
		"players":
			_pretend_ranking(value.get_slice(" ", 0).to_int(), value.get_slice(" ", 1).to_int())
		"wait":
			await get_tree().create_timer(value.to_float()).timeout
		"press":
			_send(value, true)
			await get_tree().create_timer(TAP_TIME).timeout
			_send(value, false)
			await get_tree().create_timer(TAP_TIME).timeout
		"hold":
			_send(value, true)
		"release":
			_send(value, false)
		"touch":
			var place: PackedFloat64Array = value.split_floats(" ")
			var touch: InputEventScreenTouch = InputEventScreenTouch.new()
			touch.index = int(place[0])
			touch.pressed = true
			_fingers[touch.index] = Vector2(place[1], place[2])
			touch.position = _to_window(_fingers[touch.index])
			Input.parse_input_event(touch)
		"drag":
			var place: PackedFloat64Array = value.split_floats(" ")
			var drag: InputEventScreenDrag = InputEventScreenDrag.new()
			drag.index = int(place[0])
			var target: Vector2 = Vector2(place[1], place[2])
			drag.position = _to_window(target)
			drag.relative = _to_window(target) - _to_window(_fingers[drag.index])
			_fingers[drag.index] = target
			Input.parse_input_event(drag)
		"lift":
			var touch: InputEventScreenTouch = InputEventScreenTouch.new()
			touch.index = value.to_int()
			touch.position = _to_window(_fingers[touch.index])
			Input.parse_input_event(touch)
		"frames":
			var total: float = 0.0
			var slow: int = 0
			for time: float in _frame_times:
				total += time
				slow += int(time > 25.0)
			_frame_times.sort()
			if not _frame_times.is_empty():
				print("FRAMES %-28s average %5.1f ms   worst %6.1f ms   %d of %d frames too late" % [
					value, total / _frame_times.size(), _frame_times[-1], slow, _frame_times.size()])
			_frame_times.clear()
		"speed":
			Engine.time_scale = value.to_float()
		"scene":
			get_tree().change_scene_to_file(value)
			await get_tree().scene_changed
		"set":
			var target: Node = get_node("/root/" + value.get_slice(".", 0))
			var path: String = value.get_slice("=", 0).get_slice(".", 1)
			target.set_indexed(path, str_to_var(value.get_slice("=", 1)))
		"eval":
			var expression: Expression = Expression.new()
			if expression.parse(value) == OK:
				print("EVAL ", value, " = ", expression.execute([], get_tree().current_scene))
			else:
				push_error("Cannot understand `%s`: %s" % [value, expression.get_error_text()])
		"shot":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join(value + ".png"))
			print("SHOT ", value)


## Places are given in game coordinates, events arrive in window coordinates.
func _to_window(place: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * place


func _send(action: String, is_pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = is_pressed
	Input.parse_input_event(event)


func _pretend_ranking(number: int, own_rank: int) -> void:
	var server: FakeLeaderboard = FakeLeaderboard.new()
	server.name = "FakeLeaderboard"
	get_tree().root.add_child(server)
	var names: PackedStringArray = ["Frisk", "Chara", "Sans", "小花", "Papyrus", "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWW", "Undyne", "さくら", "Alphys", "Toriel"]
	for index: int in number:
		var score: int = 10100 + (number - index) * 100
		var is_own: bool = index + 1 == own_rank
		var id: String = server.add_player(Save.profile.name if is_own else names[index % names.size()], score)
		if is_own:
			Leaderboard.record.improve(score, Save.profile.name)
			Leaderboard.record.submitted_exp = score
			Leaderboard.record.leaderboard_player_id = id
			Leaderboard.record.last_rank = own_rank
