extends Node
## Plays attacks at high speed and checks that they work and clean up after themselves.
##
## godot --headless --path . res://Tests/attack_test.tscn -- 0 1 2
##
## The heart presses random keys the whole time. An attack fails if it does not end in time, if the
## heart leaves the box, or if something is left behind.

const SPEED: int = 8
const TIME_LIMIT: float = 60.0
const KEYS: Array[StringName] = [&"left", &"right", &"up", &"down", &"accept"]

var _save_guard: SaveGuard = SaveGuard.new()
var _battle: Battle
var _failures: int = 0
var _clock: float = 0.0
var _hits: int = 0
var _escapes: int = 0
var _most_nodes: int = 0


func _ready() -> void:
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	var indices: PackedStringArray = OS.get_cmdline_user_args()
	if indices.is_empty():
		for i: int in AttackCatalog.count():
			indices.append(str(i))
	for index: String in indices:
		await _test(index.to_int())
	print("ATTACK TEST: %d attacks, %d failures" % [indices.size(), _failures])
	_save_guard.clean_up()
	get_tree().quit(mini(_failures, 1))


func _physics_process(delta: float) -> void:
	_clock += delta
	if _battle == null or not _battle.soul.is_in_control:
		return
	if randf() < 0.1:
		var event: InputEventAction = InputEventAction.new()
		event.action = KEYS.pick_random()
		event.pressed = randf() < 0.6
		Input.parse_input_event(event)
	_most_nodes = maxi(_most_nodes, get_tree().get_node_count())
	if not _battle.box.get_rect().grow(-BattleBox.BORDER).has_point(_battle.soul.position):
		_escapes += 1


func _test(index: int) -> void:
	Session.single_attack = index
	_battle = (load(Scenes.BATTLE) as PackedScene).instantiate()
	add_child(_battle)
	_battle.soul.health.raise_maximum(100000)
	_battle.soul.health.heal(100000)
	await get_tree().process_frame
	var nodes_before: int = get_tree().get_node_count()
	_hits = 0
	_escapes = 0
	_most_nodes = 0
	var on_hit: Callable = func() -> void: _hits += 1
	_battle.soul.health.changed.connect(on_hit)
	_battle.play(EventSequence.new())
	_clock = 0.0
	while not _battle.soul.is_in_control:
		await get_tree().physics_frame
	_clock = 0.0
	while _battle.soul.is_in_control and _clock < TIME_LIMIT:
		await get_tree().physics_frame
	var duration: float = _clock
	for action: StringName in KEYS:
		Input.action_release(action)
	for i: int in 200:
		await get_tree().physics_frame
	var leftovers: int = get_tree().get_node_count() - nodes_before
	var problems: PackedStringArray = []
	if duration >= TIME_LIMIT:
		problems.append("does not end")
	if _escapes > 0:
		problems.append("heart was outside for %d ticks" % _escapes)
	if leftovers != 0:
		problems.append("%d nodes left behind" % leftovers)
	_failures += mini(problems.size(), 1)
	print("%2d %-50s %5.1f s  %3d hits  %4d nodes  %s" % [
		index, AttackCatalog.title(index), duration, _hits, _most_nodes,
		"ok" if problems.is_empty() else "FAILED: " + ", ".join(problems)])
	_battle.free()
	_battle = null
