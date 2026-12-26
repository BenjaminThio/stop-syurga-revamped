@tool
class_name Leg
extends Node2D
## A leg that kicks to and fro while it is yellow. Shooting it switches the kicking on and off.

@export var is_facing_right: bool = false:
	set(value):
		is_facing_right = value
		scale.x = -1.0 if value else 1.0
@export var is_kicking: bool = false:
	set(value):
		is_kicking = value
		modulate = Color.YELLOW if value else Color.WHITE
@export var kick_distance: float = 50.0
## Seconds it needs to travel [member kick_distance].
@export var kick_time: float = 1.0

var _tween: Tween
var _target_x: float = 0.0

@onready var _hit_box: HitBox = $HitBox


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_target_x = kick_distance
	_hit_box.shot.connect(_toggle)
	if is_kicking:
		_kick()


func _toggle() -> void:
	is_kicking = not is_kicking
	if is_kicking:
		_kick()
	elif _tween != null:
		_tween.kill()


func _kick() -> void:
	var time: float = absf(_target_x - _hit_box.position.x) / kick_distance * kick_time
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(_hit_box, ^"position:x", _target_x, time).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_turn_around)


func _turn_around() -> void:
	_target_x = -_target_x
	_kick()
