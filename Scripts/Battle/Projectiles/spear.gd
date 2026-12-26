class_name Spear
extends Projectile
## Flies at the green soul.

## Distance from the soul at which spears appear.
const SPAWN_DISTANCE: float = 320.0

## The side of the soul it arrives from, which is where the shield has to be.
var side: Vector2 = Vector2.DOWN


## [param flight] is the direction of travel, [param speed] in pixels per second.
func launch(flight: Vector2, speed: float) -> void:
	side = -flight
	position = side * SPAWN_DISTANCE
	rotation = flight.angle() + PI / 2.0
	velocity = flight * speed


## It becomes the next spear to arrive.
func mark_as_next() -> void:
	pass
