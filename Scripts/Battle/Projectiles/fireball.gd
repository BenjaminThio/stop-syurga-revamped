class_name Fireball
extends Projectile
## Waits where a [FireHand] left it, then flies at the soul.

const SPEED: float = 300.0
const FLICKER_TIME: float = 0.1

var _flicker_time_left: float = FLICKER_TIME

@onready var _sprite: Sprite2D = $Sprite


func _physics_process(delta: float) -> void:
	super(delta)
	_flicker_time_left -= delta
	if _flicker_time_left <= 0.0:
		_flicker_time_left += FLICKER_TIME
		_sprite.flip_h = not _sprite.flip_h


func fly_to(target: Vector2) -> void:
	velocity = global_position.direction_to(target) * SPEED
