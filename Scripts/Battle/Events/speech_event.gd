class_name SpeechEvent
extends BattleEvent
## The villain speaks.

var _lines: PackedStringArray
var _is_slow: bool


func _init(lines: PackedStringArray, is_slow: bool) -> void:
	_lines = lines
	_is_slow = is_slow


func run(battle: Battle) -> void:
	battle.villain.is_spinning = false
	await battle.villain.speech.say(_lines, _is_slow)
	battle.villain.is_spinning = not battle.villain.health.is_depleted()
