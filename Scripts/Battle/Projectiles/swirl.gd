class_name Swirl
extends Node2D
## A ring of spears that closes in on one spot like a whirlpool.

const FADE_TIME: float = 0.3
const CLOSE_TIME: float = 3.5
const SPIN_TIME: float = 5.0
const SPIN_ANGLE: float = deg_to_rad(270.0)
const LIFETIME: float = 2.3


func _ready() -> void:
	modulate.a = 0.0
	var motion: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_parallel()
	motion.set_ease(Tween.EASE_OUT)
	motion.tween_property(self, ^"modulate:a", 1.0, FADE_TIME)
	motion.tween_property(self, ^"rotation", SPIN_ANGLE, SPIN_TIME).set_trans(Tween.TRANS_QUINT)
	for spear: HitBox in _spears():
		motion.tween_property(spear, ^"position", Vector2.ZERO, CLOSE_TIME).set_trans(Tween.TRANS_SINE)
	var ending: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	ending.tween_interval(LIFETIME)
	ending.tween_callback(_disarm)
	ending.tween_property(self, ^"modulate:a", 0.0, FADE_TIME)
	ending.tween_callback(queue_free)


func _disarm() -> void:
	for spear: HitBox in _spears():
		spear.hurts = false


func _spears() -> Array[HitBox]:
	var result: Array[HitBox] = []
	result.assign(get_children())
	return result
