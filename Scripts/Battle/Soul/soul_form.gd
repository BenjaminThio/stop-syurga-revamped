@abstract
class_name SoulForm
extends RefCounted
## How the soul moves and what its buttons do. One subclass per colour.
##
## Everything that identifies a form lives in [constant Soul.COLORS] and [method Soul.create_form].

const SPEED: float = 150.0

var soul: Soul


func _init(new_soul: Soul) -> void:
	soul = new_soul


## Called when the soul takes this form.
func enter() -> void:
	pass


## Called when the soul takes another form, and when the enemy turn is over.
func exit() -> void:
	pass


## Called once per physics tick while the player is in control.
@abstract func move(delta: float) -> void


@warning_ignore("unused_parameter")
func handle_input(event: InputEvent) -> void:
	pass


func _walk_freely() -> void:
	soul.velocity = Vector2(Input.get_axis(&"left", &"right"), Input.get_axis(&"up", &"down")).sign() * SPEED
	soul.move_and_slide()
