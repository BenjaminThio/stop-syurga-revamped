class_name KindnessForm
extends SoulForm
## Green: cannot move, but turns a shield against spears.

const DIRECTIONS: Dictionary[StringName, Vector2] = {
	&"up": Vector2.UP,
	&"right": Vector2.RIGHT,
	&"down": Vector2.DOWN,
	&"left": Vector2.LEFT,
}


func enter() -> void:
	soul.shield.raise()


func exit() -> void:
	soul.shield.lower()


func move(_delta: float) -> void:
	soul.velocity = Vector2.ZERO
	soul.shield.block_spears()


func handle_input(event: InputEvent) -> void:
	for action: StringName in DIRECTIONS:
		if event.is_action_pressed(action) and not DirectionPad.is_minor(event):
			soul.shield.face(DIRECTIONS[action])
			return
	if Touch.is_active:
		_face_what_is_left(event)


## A thumb slides from "up" to "up and right" and back. Then the shield has to come back, too.
func _face_what_is_left(event: InputEvent) -> void:
	if DirectionPad.is_lifted(event) or not DIRECTIONS.keys().any(func(action: StringName) -> bool: return event.is_action_released(action)):
		return
	for action: StringName in DIRECTIONS:
		if Input.is_action_pressed(action):
			soul.shield.face(DIRECTIONS[action])
			return
