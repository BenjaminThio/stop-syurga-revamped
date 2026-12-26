class_name YellowSpear
extends Spear
## Swings around the soul at the last moment and strikes from the opposite side.

const SWING_DISTANCE: float = 90.0
const SWING_TIME: float = 0.3

var _speed: float = 0.0
var _flight: Vector2 = Vector2.UP


## It appears on the wrong side and flies backwards towards the soul first.
func launch(flight: Vector2, speed: float) -> void:
	_flight = flight
	_speed = speed
	side = -flight
	position = flight * SPAWN_DISTANCE
	rotation = flight.angle() + PI / 2.0
	velocity = -flight * speed


func _physics_process(delta: float) -> void:
	super(delta)
	if velocity.dot(_flight) < 0.0 and position.length() <= SWING_DISTANCE:
		_swing()


func _swing() -> void:
	velocity = Vector2.ZERO
	var start: float = position.angle()
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_place_on_circle, start, start - PI, SWING_TIME)
	tween.tween_callback(func() -> void: velocity = _flight * _speed)


func _place_on_circle(angle: float) -> void:
	position = Vector2.from_angle(angle) * SWING_DISTANCE
