class_name TouchPlacement
extends Node
## Moves its parent to another place while the touch controls would cover it.

@export var touch_position: Vector2

var _usual_position: Vector2

@onready var _control: Control = get_parent()


func _ready() -> void:
	_usual_position = _control.position
	Touch.active_changed.connect(_place)
	_place()


func _place() -> void:
	_control.position = touch_position if Touch.is_active else _usual_position
