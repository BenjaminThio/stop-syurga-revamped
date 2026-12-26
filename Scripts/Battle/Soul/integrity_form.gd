class_name IntegrityForm
extends SoulForm
## Blue: falls, and jumps higher the longer up is held.

const GRAVITY: float = 420.0
const JUMP_SPEED: float = 290.0


func move(delta: float) -> void:
	soul.velocity.x = signf(Input.get_axis(&"left", &"right")) * SPEED
	if soul.is_on_floor():
		if Input.is_action_pressed(&"up"):
			soul.velocity.y = -JUMP_SPEED
	else:
		soul.velocity.y += GRAVITY * delta
		if soul.velocity.y < 0.0 and not Input.is_action_pressed(&"up"):
			soul.velocity.y = 0.0
	soul.move_and_slide()
