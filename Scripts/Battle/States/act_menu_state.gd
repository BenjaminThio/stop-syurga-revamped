class_name ActMenuState
extends OptionMenuState

const OPTIONS: Array[StringName] = [
	&"ACT_CHECK", &"ACT_GREET", &"ACT_EXPLAIN", &"ACT_TEASE", &"ACT_HUG", &"ACT_CHANGE_MUSIC",
]
const GREET_ATTACK_BONUS: int = 2
const TEASE_ATTACK_BONUS: int = 7

var _greet_count: int = 0


func _init(new_battle: Battle) -> void:
	super(new_battle)
	_cancel_state = Battle.TARGET_SELECT


func enter(payload: Variant) -> void:
	super(payload)
	battle.music_picker.picked.connect(_on_music_picked)
	battle.music_picker.cancelled.connect(_on_music_cancelled)


func exit() -> void:
	super()
	battle.music_picker.picked.disconnect(_on_music_picked)
	battle.music_picker.cancelled.disconnect(_on_music_cancelled)


func _texts() -> PackedStringArray:
	return _translate(OPTIONS)


func _on_chosen(index: int) -> void:
	match OPTIONS[index]:
		&"ACT_CHECK":
			_check()
		&"ACT_GREET":
			_greet()
		&"ACT_EXPLAIN":
			_perform(EventSequence.new().narrate(_lines("EXPLAIN")))
		&"ACT_TEASE":
			battle.villain.attack += TEASE_ATTACK_BONUS
			_perform(EventSequence.new().narrate(_lines("TEASE")))
		&"ACT_HUG":
			_perform(EventSequence.new().narrate(_lines("HUG")).speak(Lang.lines("HUG_REPLY")))
		&"ACT_CHANGE_MUSIC":
			battle.option_panel.menu.freeze()
			battle.music_picker.pick()


func _check() -> void:
	var values: Dictionary = {
		"name": battle.villain.display_name(),
		"attack": battle.villain.attack,
		"defense": battle.villain.defense,
	}
	_perform(EventSequence.new().narrate(Lang.lines("CHECK", values)))


## He takes it badly, then ignores it, then wonders.
func _greet() -> void:
	var sequence: EventSequence = EventSequence.new()
	if _greet_count == 0:
		battle.villain.attack += GREET_ATTACK_BONUS
		sequence.narrate(_lines("GREET_FIRST"))
	else:
		var reaction: StringName = &"GREET_IGNORED" if _greet_count == 1 else &"GREET_PUZZLED"
		sequence.narrate([Lang.text(&"GREET_AGAIN", {"name": battle.villain.display_name()}), Lang.text(reaction)])
	_greet_count += 1
	_perform(sequence)


func _lines(prefix: String) -> PackedStringArray:
	return Lang.lines(prefix, {"name": battle.villain.display_name()})


func _perform(sequence: EventSequence) -> void:
	_leave_menus()
	battle.play(sequence)


func _on_music_picked(stream: AudioStream) -> void:
	Audio.play_music(stream)
	_leave_menus()
	machine.go(Battle.ENEMY_TURN)


func _on_music_cancelled() -> void:
	battle.option_panel.menu.activate()
