class_name CallEvent
extends BattleEvent
## Calls a function between two texts.

var _action: Callable


func _init(action: Callable) -> void:
	_action = action


func run(_battle: Battle) -> void:
	await _action.call()
