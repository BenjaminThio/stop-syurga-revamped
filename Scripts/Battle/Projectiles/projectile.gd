class_name Projectile
extends HitBox
## A hit box that flies in a straight line and removes itself once it is far outside the screen.

const BOUNDS: Rect2 = Rect2(-150.0, -150.0, 1452.0, 948.0)

var velocity: Vector2 = Vector2.ZERO


func _physics_process(delta: float) -> void:
	position += velocity * delta
	if not BOUNDS.has_point(global_position):
		queue_free()
