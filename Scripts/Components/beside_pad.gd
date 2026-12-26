class_name BesidePad
extends Node
## Moves a menu to the right while the direction pad would cover it, and only as far as needed. The
## wider the phone, the further the pad is beside the picture.

const GAP: float = 24.0

## What the pad would cover.
@export var covered: Control
## What has to stay in line with it.
@export var companions: Array[Control]

var _shift: float = 0.0


func _ready() -> void:
	Touch.active_changed.connect(_place)
	Touch.screen_fit.changed.connect(_place)
	_place()


func _place() -> void:
	var pad_end: float = Touch.covered_left()
	var usual_place: float = covered.position.x - _shift
	var shift: float = maxf(pad_end + GAP - usual_place, 0.0) if pad_end > 0.0 else 0.0
	covered.position.x += shift - _shift
	for companion: Control in companions:
		companion.position.x += shift - _shift
	_shift = shift
