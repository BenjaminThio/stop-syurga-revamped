class_name Croissant
extends HitBox
## A boomerang: flies across the web, waits, and comes back.

const DISTANCE: float = 450.0
const FLY_TIME: float = 2.0
const WAIT_TIME: float = 0.3
const RETURN_TIME: float = 3.0
const SPIN_SPEED: float = deg_to_rad(471.0)
const EXIT_MARGIN: float = 30.0

## 1 flies to the right first, -1 to the left.
var direction: float = 1.0


func _ready() -> void:
	var exit_x: float = -EXIT_MARGIN if direction > 0.0 else ScreenFit.GAME_SIZE.x + EXIT_MARGIN
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(self, ^"position:x", position.x + DISTANCE * direction, FLY_TIME).set_delay(0.1)
	tween.tween_property(self, ^"position:x", exit_x, RETURN_TIME).set_delay(WAIT_TIME)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	rotation += SPIN_SPEED * delta
