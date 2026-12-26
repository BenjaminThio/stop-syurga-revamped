class_name Shard
extends AnimatedSprite2D
## A piece of the broken heart.

const GRAVITY: float = 180.0

var _velocity: Vector2 = Vector2(randf_range(-210.0, 210.0), randf_range(-300.0, 60.0))


func _ready() -> void:
	play(&"shard_rotate")


func _process(delta: float) -> void:
	_velocity.y += GRAVITY * delta
	position += _velocity * delta
