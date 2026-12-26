class_name EventSequence
extends RefCounted
## A list of events that happen one after the other, and the battle state that follows.
##
## [codeblock]
## battle.play(EventSequence.new()
##         .narrate(Lang.lines("HUG"))
##         .speak(Lang.lines("HUG_REPLY"))
##         .then(Battle.ENEMY_TURN))
## [/codeblock]
## New kinds of events only need a new [BattleEvent] class. The code that runs them stays the same.

var next_state: StringName = Battle.ENEMY_TURN

var _events: Array[BattleEvent] = []


## Every line is a page of its own.
func narrate(lines: PackedStringArray) -> EventSequence:
	for line: String in lines:
		_events.append(NarrationEvent.new([line]))
	return self


## All lines are on the same page.
func narrate_page(lines: PackedStringArray) -> EventSequence:
	_events.append(NarrationEvent.new(lines))
	return self


func speak(lines: PackedStringArray, is_slow: bool = false) -> EventSequence:
	_events.append(SpeechEvent.new(lines, is_slow))
	return self


func do(action: Callable) -> EventSequence:
	_events.append(CallEvent.new(action))
	return self


func then(state: StringName) -> EventSequence:
	next_state = state
	return self


func run(battle: Battle) -> void:
	for event: BattleEvent in _events:
		# Most events take a while, which the compiler cannot know from the abstract class.
		@warning_ignore("redundant_await")
		await event.run(battle)
