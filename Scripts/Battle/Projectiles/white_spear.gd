class_name WhiteSpear
extends Projectile
## Appears next to the box, turns towards the soul, follows it for a moment and then strikes.

const SPEED: float = 300.0
const APPEAR_TIME: float = 0.5
const AIM_TIME: float = 0.4

var target: Node2D


func _ready() -> void:
	hurts = false
	modulate.a = 0.0
	var goal: float = _angle_to_target()
	rotation = goal - PI
	Audio.play(&"spearappear")
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"modulate:a", 1.0, APPEAR_TIME)
	tween.parallel().tween_property(self, ^"rotation", goal, APPEAR_TIME)
	tween.tween_method(_follow_target, 0.0, 1.0, AIM_TIME)
	tween.tween_callback(_strike)


func _angle_to_target() -> float:
	return global_position.angle_to_point(target.global_position)


func _follow_target(_progress: float) -> void:
	rotation = _angle_to_target()


func _strike() -> void:
	hurts = true
	velocity = Vector2.from_angle(rotation) * SPEED
	Audio.play(&"arrow")
