class_name TargetLine
extends Node2D
## The name of the villain with his health next to it.

const BAR_GAP: float = 40.0

@onready var _name: LocalizedLabel = $Name
@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	hide()


func present(villain: Villain, shows_health: bool) -> void:
	_name.text = "* " + villain.display_name()
	modulate = Color.YELLOW if villain.is_spareable else Color.WHITE
	_bar.max_value = villain.health.maximum
	_bar.value = villain.health.current
	_bar.visible = shows_health
	# A label knows the size of its text at once. Only its container would need a frame.
	_bar.position.x = _name.position.x + _name.get_minimum_size().x + BAR_GAP
	show()
