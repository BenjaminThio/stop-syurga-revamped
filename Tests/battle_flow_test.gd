extends Node
## Plays whole battles with simulated keys and checks that every path ends where it should.
##
## godot --headless --path . res://Tests/battle_flow_test.tscn -- acts items fight
##
## Without arguments all tests run. Your own save file is put back at the end.

const SPEED: int = 8

var _failures: PackedStringArray = []
var _test_name: String = ""
var _checks: int = 0
var _save_guard: SaveGuard = SaveGuard.new()

var _battle: Battle:
	get:
		return get_tree().current_scene as Battle


func _ready() -> void:
	Engine.time_scale = SPEED
	Engine.physics_ticks_per_second = 60 * SPEED
	Engine.max_physics_steps_per_frame = 8 * SPEED
	_run.call_deferred()


func _run() -> void:
	# Step out of the way: the battle has to be the current scene, as in the game.
	get_tree().current_scene = null
	var tests: Dictionary[String, Callable] = {
		"opening": _test_opening,
		"fall": _test_fall,
		"acts": _test_acts,
		"items": _test_items,
		"fight": _test_fight,
		"victory": _test_victory,
		"level_up": _test_level_up,
		"mercy": _test_mercy,
		"flee": _test_flee,
		"death": _test_death,
		"practice": _test_practice,
		"spears": _test_spears,
		"last_tick": _test_last_tick,
		"bullets": _test_bullets,
		"fast_keys": _test_fast_keys,
		"option_width": _test_option_width,
	}
	var names: PackedStringArray = OS.get_cmdline_user_args()
	for test_name: String in tests:
		if names.is_empty() or names.has(test_name):
			_test_name = test_name
			await tests[test_name].call()
			print("done: ", test_name)
	for failure: String in _failures:
		print("FAILED ", failure)
	print("BATTLE FLOW TEST: %d checks, %d failures" % [_checks, _failures.size()])
	_save_guard.clean_up()
	get_tree().quit(mini(_failures.size(), 1))


func _test_opening() -> void:
	await _start(Session.STORY_MODE)
	_expect(_is_in(Battle.OPENING) or _is_in(Battle.EVENTS), "starts with the opening")
	_expect(not Audio.music.playing, "no music before he has spoken")
	_expect(_battle.villain.position == BattleLayout.VILLAIN_POSITION, "the villain stands where the encounter left him")
	_expect(_battle.soul.position == BattleLayout.SOUL_POSITION and _battle.soul.visible, "the soul is where the encounter left it")
	_expect(_battle.soul.position.is_equal_approx(_battle.actions.button_position(ActionBar.Action.FIGHT)), "and that is the FIGHT button")
	var soul_scale: Vector2 = (_battle.soul.get_node(^"Sprite") as Node2D).global_scale
	_expect(soul_scale.is_equal_approx(BattleLayout.SOUL_SCALE), "with the same size: %s" % soul_scale)
	var villain_scale: Vector2 = (_battle.villain.get_node(^"Sprite") as Node2D).scale
	_expect(villain_scale == BattleLayout.VILLAIN_SCALE, "the villain has the size the encounter gave him")
	await _mash_until(Battle.ACTION_SELECT)
	_expect(Audio.music.playing, "music plays afterwards")


## From the encounter into the battle: the soul must be visible in every single frame.
func _test_fall() -> void:
	Session.single_attack = Session.STORY_MODE
	Scenes.prepare(Scenes.BATTLE)
	get_tree().change_scene_to_file(Scenes.ENCOUNTER)
	await get_tree().scene_changed
	var encounter: Encounter = get_tree().current_scene
	var machine: StateMachine = encounter.get_node(^"StateMachine")
	machine.go(&"Fall")
	var missing: int = 0
	var frames: int = 0
	var soul: Node2D = encounter.battle_fall.get_node(^"Soul")
	var last_place: Vector2 = soul.position
	while frames < 3000 and not (_battle != null and _is_in(Battle.EVENTS)):
		await get_tree().process_frame
		frames += 1
		var scene: Node = get_tree().current_scene
		if scene is Encounter:
			last_place = soul.position
		missing += int(scene == null or (scene is Battle and not _battle.soul.is_visible_in_tree()))
	_expect(missing == 0, "the soul is never gone: %d of %d frames" % [missing, frames])
	_expect(_battle != null and last_place.is_equal_approx(_battle.soul.position), "and does not jump: %s" % last_place)
	_expect(_battle.box.modulate.a == 1.0 and _battle.actions.modulate.a == 1.0, "the screen of the battle has appeared")
	_expect(not Scenes.is_changing, "keys work again")


func _test_acts() -> void:
	await _start_at_menu()
	var expected_attack: PackedInt32Array = [3, 5, 5, 12, 12]
	for option: int in 5:
		await _choose_action(ActionBar.Action.ACT)
		await _press(&"accept")
		await _choose_option(option)
		_expect(_is_in(Battle.EVENTS), "option %d tells something" % option)
		await _mash_until(Battle.ENEMY_TURN)
		_expect(_battle.villain.attack == expected_attack[option],
				"attack after option %d is %d" % [option, _battle.villain.attack])
		await _end_enemy_turn()
	for greeting: int in 2:
		await _choose_action(ActionBar.Action.ACT)
		await _press(&"accept")
		await _choose_option(1)
		await _mash_until(Battle.ENEMY_TURN)
		await _end_enemy_turn()
	_expect(_battle.villain.attack == 12, "only the first greeting makes him angry")
	# Cancelling goes back one step at a time.
	await _choose_action(ActionBar.Action.ACT)
	await _press(&"accept")
	_expect(_is_in(Battle.ACT_MENU), "act menu opens")
	await _press(&"cancel")
	_expect(_is_in(Battle.TARGET_SELECT), "cancel returns to the target")
	await _press(&"cancel")
	_expect(_is_in(Battle.ACTION_SELECT), "cancel returns to the buttons")


func _test_items() -> void:
	await _start_at_menu()
	var count: int = _battle.items.size()
	_battle.soul.health.damage(70)
	var previous: int = _battle.soul.health.current
	while not _battle.items.is_empty():
		await _choose_action(ActionBar.Action.ITEM)
		_expect(_is_in(Battle.ITEM_MENU), "item menu opens with %d items" % count)
		# Turn the page and back, then eat the last item of the page.
		for step: int in 4:
			await _press(&"right")
		for step: int in 3:
			await _press(&"down")
		await _press(&"accept")
		count -= 1
		_expect(_battle.items.size() == count, "%d items left, expected %d" % [_battle.items.size(), count])
		_expect(_battle.soul.health.current > previous or _battle.soul.health.is_full(), "it heals")
		previous = _battle.soul.health.current
		await _mash_until(Battle.ENEMY_TURN)
		await _end_enemy_turn()
	await _choose_action(ActionBar.Action.ITEM)
	_expect(_is_in(Battle.ACTION_SELECT), "nothing happens without items")


func _test_fight() -> void:
	await _start_at_menu()
	var health: Health = _battle.villain.health
	# Every hit takes away something between the minimum and the maximum.
	for delay: float in [0.1, 0.5, 0.75, 1.0] as Array[float]:
		var before: int = health.current
		await _choose_action(ActionBar.Action.FIGHT)
		await _press(&"accept")
		await _wait(delay)
		await _press(&"accept")
		await _until(func() -> bool: return _is_in(Battle.ENEMY_TURN), "the turn ends")
		var damage: int = before - health.current
		_expect(damage >= FightState.MIN_DAMAGE and damage <= FightState.MAX_DAMAGE, "damage is %d" % damage)
		await _end_enemy_turn()
	var untouched: int = health.current
	await _choose_action(ActionBar.Action.FIGHT)
	await _press(&"accept")
	await _until(func() -> bool: return _is_in(Battle.ENEMY_TURN), "a miss ends the turn")
	_expect(health.current == untouched, "a miss does no damage")
	await _end_enemy_turn()
	var perfect_hits: int = Save.profile.perfect_hits
	await _choose_action(ActionBar.Action.FIGHT)
	await _press(&"accept")
	var meter: DamageMeter = _battle.get_child(-1)
	(meter.get_node(^"Slider") as Node2D).position.x = 0.0
	meter.stopped.emit(1.0)
	await _until(func() -> bool: return _is_in(Battle.ENEMY_TURN), "a perfect hit ends the turn")
	_expect(untouched - health.current == FightState.MAX_DAMAGE, "a perfect hit does maximum damage")
	_expect(Save.profile.perfect_hits == perfect_hits + 1, "perfect hits are counted")


func _test_victory() -> void:
	await _start_at_menu()
	var victories: int = Save.profile.victories
	var gold: int = Save.profile.gold
	await _defeat()
	_expect(Save.profile.victories == victories + 1, "victory is counted once")
	_expect(Save.profile.gold == gold + 100, "gold is added")
	await _expect_scene(Scenes.ENCOUNTER)
	_expect(Session.is_walking_to_exit, "the walk to the exit follows")
	Session.is_walking_to_exit = false


func _test_level_up() -> void:
	Save.profile.experience = 14950
	await _start_at_menu()
	_expect(_battle.soul.health.maximum == 80, "starts with 80 health")
	await _defeat()
	_expect(Save.profile.level() == 17, "level 17 is reached")
	await _expect_scene(Scenes.ENCOUNTER)
	Session.is_walking_to_exit = false
	Save.profile.experience = 10000


func _test_mercy() -> void:
	await _start_at_menu()
	_battle.villain.is_spareable = false
	await _choose_action(ActionBar.Action.MERCY)
	await _choose_option(0)
	await _mash_until(Battle.ENEMY_TURN)
	await _end_enemy_turn()
	_battle.villain.is_spareable = true
	await _choose_action(ActionBar.Action.MERCY)
	await _choose_option(0)
	await _expect_scene(Scenes.MAIN_MENU)


func _test_flee() -> void:
	for form: Soul.Form in [Soul.Form.DETERMINATION, Soul.Form.JUSTICE, Soul.Form.PERSEVERANCE] as Array[Soul.Form]:
		await _start_at_menu()
		_battle.soul.change_form(form)
		await _choose_action(ActionBar.Action.MERCY)
		await _press(&"down")
		await _press(&"accept")
		_expect(_is_in(Battle.FLED), "flees")
		await _expect_scene(Scenes.MAIN_MENU)


## Dies in the middle of one attack of every kind.
func _test_death() -> void:
	for attack: int in [0, 1, 4, 5, 6, 7, 12, 19] as Array[int]:
		await _start_at_menu()
		var deaths: int = Save.profile.deaths
		_battle.next_attack = attack
		_battle.play(EventSequence.new())
		await _until(func() -> bool: return _battle.soul.is_in_control, "attack %d starts" % attack)
		await _wait(2.5)
		_battle.soul.health.damage(1000)
		await _until(func() -> bool: return _is_in(Battle.GAME_OVER), "game over")
		_expect(Save.profile.deaths == deaths + 1, "death is counted once")
		var end: float = 60.0
		while get_tree().current_scene is Battle and end > 0.0:
			await _press(&"accept")
			end -= 0.1
		await _expect_scene(Scenes.MAIN_MENU)


func _test_practice() -> void:
	Save.settings.endless = true
	await _start(13)
	await _until(func() -> bool: return _is_in(Battle.ACTION_SELECT), "practice starts in the menu")
	await _choose_action(ActionBar.Action.ITEM)
	await _press(&"accept")
	_expect(_battle.items.size() == Item.starting_items().size(), "practice does not use up items")
	await _mash_until(Battle.ENEMY_TURN)
	await _end_enemy_turn()
	_expect(_battle.next_attack == 13, "practice repeats the attack")
	await _choose_action(ActionBar.Action.FIGHT)
	await _press(&"accept")
	await _wait(0.5)
	await _press(&"accept")
	await _until(func() -> bool: return _is_in(Battle.ENEMY_TURN), "the turn ends")
	_expect(_battle.villain.health.is_full(), "endless practice does not hurt him")
	await _end_enemy_turn()
	Save.settings.endless = false
	_battle.villain.health.damage(_battle.villain.health.maximum - 1)
	await _choose_action(ActionBar.Action.FIGHT)
	await _press(&"accept")
	await _wait(0.5)
	await _press(&"accept")
	await _until(func() -> bool: return _is_in(Battle.EVENTS), "practice can be won")
	while get_tree().current_scene is Battle and not Scenes.is_changing:
		await _press(&"accept")
	await _expect_scene(Scenes.SINGLE_ATTACK)
	Session.single_attack = Session.STORY_MODE


## The green soul blinks after a hit. The next spears must still end at the soul.
func _test_spears() -> void:
	await _start(1)
	_battle.soul.health.raise_maximum(9000)
	_battle.soul.health.heal(9000)
	(_battle.get_node(^"States") as StateMachine).go(Battle.ENEMY_TURN)
	await _until(func() -> bool: return _battle.soul.is_in_control, "his attack starts")
	var passed: Dictionary[Spear, bool] = {}
	var hits: int = _battle.soul.health.current
	while _battle.soul.is_in_control:
		for attack: Node in _battle.arena.get_children():
			for child: Node in attack.get_children():
				var spear: Spear = child as Spear
				if spear != null and spear.position.dot(spear.side) < -40.0:
					passed[spear] = true
		await get_tree().physics_frame
	hits -= _battle.soul.health.current
	_expect(hits > 0, "the soul was hit without the shield")
	_expect(passed.is_empty(), "%d spears flew through the soul" % passed.size())
	Session.single_attack = Session.STORY_MODE


## He dies in the tick in which the attack ends: only the game over screen may open.
func _test_last_tick() -> void:
	await _start_at_menu()
	# Its beams hurt until the end.
	_battle.next_attack = 6
	(_battle.get_node(^"States") as StateMachine).go(Battle.ENEMY_TURN)
	await _until(func() -> bool: return _battle.soul.is_in_control, "his attack starts")
	var attack: BattleAttack = _battle.arena.get_child(-1)
	_battle.soul.health.damage(100000)
	# Skips the waiting times, so the attack ends before the next tick.
	for i: int in 5:
		attack._woken.emit()
	_expect(not _is_in(Battle.ACTION_SELECT), "the menu does not open")
	await _wait(1.0)
	_expect(_is_in(Battle.GAME_OVER), "the game over screen is open")
	_expect(not _battle.actions.is_processing_unhandled_input(), "the buttons do not listen")


func _test_bullets() -> void:
	await _start_at_menu()
	_battle.next_attack = 6
	(_battle.get_node(^"States") as StateMachine).go(Battle.ENEMY_TURN)
	await _until(func() -> bool: return _battle.soul.is_in_control, "his attack starts")
	# At eight times the speed a slow frame is enough for the bullet to be gone again.
	Engine.time_scale = 1.0
	_send(&"accept", true)
	await get_tree().process_frame
	await get_tree().process_frame
	_send(&"accept", false)
	_expect(_bullet_count() > 0, "the yellow soul shoots")
	_battle.soul.health.damage(100000)
	await _wait(0.1)
	_expect(_bullet_count() == 0, "no bullet flies over the game over screen")
	Engine.time_scale = SPEED


func _bullet_count() -> int:
	var count: int = 0
	for child: Node in _battle.get_children():
		if child is Bullet and not child.is_queued_for_deletion():
			count += 1
	return count


## Very fast fingers: the direction and the confirmation in the same moment.
func _test_fast_keys() -> void:
	for delay: float in [0.0, 0.02, 0.05] as Array[float]:
		await _start_at_menu()
		_send(&"left", true)
		_send(&"left", false)
		if delay > 0.0:
			await _wait(delay)
		_send(&"accept", true)
		_send(&"accept", false)
		await _wait(0.4)
		_expect(_battle.actions.selected == ActionBar.Action.MERCY, "MERCY is selected")
		var soul: Soul = _battle.soul
		var option: Label = _battle.option_panel.menu.options[0]
		_expect(absf(soul.position.y - option.get_global_rect().get_center().y) < 2.0, "the soul stands at the first option: %s" % soul.position)
		_send(&"down", true)
		_send(&"down", false)
		_send(&"cancel", true)
		_send(&"cancel", false)
		await _wait(0.4)
		_expect(soul.position.distance_to(_battle.actions.button_position(ActionBar.Action.MERCY)) < 2.0, "and at the button after cancelling: %s" % soul.position)


## The longest names must not push the second column out of the box.
func _test_option_width() -> void:
	var language: int = Lang.index
	for new_language: int in Lang.LOCALES.size():
		Lang.index = new_language
		await _start_at_menu()
		await _choose_action(ActionBar.Action.ITEM)
		for page: int in 2:
			await _wait(0.2)
			for option: Label in _battle.option_panel.menu.options:
				_expect(option.get_global_rect().end.x <= _battle.box.get_global_rect().end.x, "%s fits: %s" % [option.text, option.get_global_rect()])
			for i: int in 2:
				await _press(&"right")
	Lang.index = language


func _start(attack: int) -> void:
	Session.single_attack = attack
	Save.profile.name = "TEST"
	get_tree().change_scene_to_file(Scenes.BATTLE)
	await get_tree().scene_changed
	await get_tree().process_frame


func _start_at_menu() -> void:
	await _start(Session.STORY_MODE)
	await _mash_until(Battle.ACTION_SELECT)


func _choose_action(action: ActionBar.Action) -> void:
	await _until(func() -> bool: return _is_in(Battle.ACTION_SELECT), "the buttons are back")
	await _until(func() -> bool: return _battle.actions.is_processing_unhandled_input(), "the buttons react")
	while _battle.actions.selected != action:
		await _press(&"right")
	await _press(&"accept")


func _choose_option(index: int) -> void:
	var menu: ChoiceMenu = _battle.option_panel.menu
	while floori(menu.index / float(menu.columns)) < floori(index / float(menu.columns)):
		await _press(&"down")
	while menu.index < index:
		await _press(&"right")
	await _press(&"accept")


func _defeat() -> void:
	_battle.villain.health.damage(_battle.villain.health.maximum - 1)
	await _choose_action(ActionBar.Action.FIGHT)
	await _press(&"accept")
	await _wait(0.5)
	await _press(&"accept")
	await _until(func() -> bool: return _battle.villain.health.is_depleted(), "he is defeated")
	var time_left: float = 90.0
	while get_tree().current_scene is Battle and not Scenes.is_changing and time_left > 0.0:
		await _press(&"accept")
		time_left -= 0.1


func _end_enemy_turn() -> void:
	await _until(func() -> bool: return _battle.soul.is_in_control, "his attack starts")
	await _wait(0.3)
	_battle.advance_attack()
	(_battle.get_node(^"States") as StateMachine).go(Battle.ACTION_SELECT)


## Confirms all texts until the battle is in [param state].
func _mash_until(state: StringName) -> void:
	var time_left: float = 60.0
	while not _is_in(state) and time_left > 0.0:
		await _press(&"accept")
		time_left -= 0.1
	_expect(time_left > 0.0, "%s is reached" % state)


func _expect_scene(path: String) -> void:
	await _until(func() -> bool:
		return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path and not Scenes.is_changing,
		"continues in " + path)


func _until(condition: Callable, what: String) -> void:
	var time_left: float = 40.0
	while time_left > 0.0 and not condition.call():
		await get_tree().process_frame
		time_left -= get_process_delta_time()
	_expect(time_left > 0.0, what)


func _is_in(state: StringName) -> bool:
	return _battle != null and (_battle.get_node(^"States") as StateMachine).is_in(state)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _press(action: StringName) -> void:
	for is_pressed: bool in [true, false] as Array[bool]:
		_send(action, is_pressed)
		await _wait(0.05)


func _send(action: StringName, is_pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = is_pressed
	Input.parse_input_event(event)


func _expect(is_true: bool, what: String) -> void:
	_checks += 1
	if not is_true:
		_failures.append("%s: %s" % [_test_name, what])
