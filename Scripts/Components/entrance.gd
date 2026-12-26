class_name Entrance
extends Node
## Lets the children of a container slide in one after another when a menu opens.
##
## Only the offset transform moves, so this also works inside containers, which set the real
## position of their children themselves.

@export var container: Control
@export var plays_on_ready: bool = true
@export var distance: Vector2 = Vector2(-48.0, 0.0)
@export var duration: float = 0.5
@export var delay_between: float = 0.05

var _tween: Tween


func _ready() -> void:
	if plays_on_ready:
		play()


func play() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var delay: float = 0.0
	for child: Node in container.get_children():
		var control: Control = child as Control
		if control == null:
			continue
		control.offset_transform_enabled = true
		control.offset_transform_position = distance
		control.modulate.a = 0.0
		_tween.tween_property(control, ^"offset_transform_position", Vector2.ZERO, duration).set_delay(delay)
		_tween.tween_property(control, ^"modulate:a", 1.0, duration).set_delay(delay)
		delay += delay_between
