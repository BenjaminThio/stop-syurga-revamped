class_name Shaker
extends Node
## Shakes its parent. Works on any node with a `position`, and always returns it to where it was.

## Set an axis to 0 to shake in one direction only.
@export var axes: Vector2 = Vector2.ONE
@export var shakes_per_second: float = 40.0

var _strength: float = 0.0
var _duration: float = 0.0
var _elapsed: float = 0.0
var _next_offset_in: float = 0.0
var _offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_process(false)


## [param strength] is the largest distance in pixels. It fades out over [param duration] seconds.
func shake(strength: float, duration: float) -> void:
	_strength = maxf(strength, _remaining_strength())
	_duration = duration
	_elapsed = 0.0
	_next_offset_in = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_elapsed += delta
	_next_offset_in -= delta
	if _elapsed >= _duration:
		_move_to(Vector2.ZERO)
		set_process(false)
	elif _next_offset_in <= 0.0:
		_next_offset_in += 1.0 / shakes_per_second
		_move_to(Vector2.from_angle(randf() * TAU) * _remaining_strength() * axes)


func _remaining_strength() -> float:
	if _duration <= 0.0 or _elapsed >= _duration:
		return 0.0
	return _strength * (1.0 - _elapsed / _duration)


## Only the difference is added, so the parent can be moved by something else at the same time.
func _move_to(offset: Vector2) -> void:
	var parent: Node = get_parent()
	parent.set(&"position", (parent.get(&"position") as Vector2) + offset - _offset)
	_offset = offset
