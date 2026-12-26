class_name Corridor
extends Node2D
## The dark corridor seen through the eyes of the player.
##
## Walking is one number, [member walked_time]. The size of what lies ahead, the brightness and the
## swaying of the head are all calculated from it, so they always fit together.

## One step with each foot.
const SWAY_PERIOD: float = 0.6
const SWAY_DEGREES: float = 0.5
## How long the head needs to come to rest after the last step.
const SWAY_FADE_TIME: float = 0.15
const BOB_HEIGHT: float = 1.5
## The light swings further when the wall it falls on is nearer.
const LIGHT_SWAY_START: float = 2.0
const LIGHT_SWAY_PER_SECOND: float = 0.5

## Seconds the player has spent walking.
var walked_time: float = 0.0
var is_walking: bool = false:
	set(value):
		if value == is_walking:
			return
		is_walking = value
		if is_walking:
			_footsteps.play()
			set_process(true)
		else:
			_footsteps.stop()

var _sway_strength: float = 0.0

@onready var light: Flashlight = $Flashlight
@onready var _exit: Sprite2D = $Exit
@onready var _blur: ColorRect = $Blur
@onready var _animations: AnimationPlayer = $AnimationPlayer
@onready var _footsteps: AudioStreamPlayer = $Footsteps
@onready var _rest_height: float = position.y


func _ready() -> void:
	set_process(false)
	_look_ahead_at(&"walk_to_villain")


## After the battle there is nothing left but the bright exit.
func show_exit() -> void:
	light.remove()
	_blur.hide()
	_exit.show()
	_look_ahead_at(&"walk_to_exit")


func has_arrived() -> bool:
	return walked_time >= _animations.current_animation_length


## The walk is as many metres long as it takes seconds.
func metres_left() -> float:
	return _animations.current_animation_length - walked_time


## The table comes out of the dark and fills the screen.
func reveal_villain() -> void:
	_animations.play(&"reveal_villain")
	await _animations.animation_finished


func _process(delta: float) -> void:
	if is_walking:
		walked_time = minf(walked_time + delta, _animations.current_animation_length)
		_animations.seek(walked_time, true)
		light.nearness = walked_time / _animations.current_animation_length
	_sway_strength = move_toward(_sway_strength, 1.0 if is_walking else 0.0, delta / SWAY_FADE_TIME)
	_sway()
	if not is_walking and _sway_strength <= 0.0:
		set_process(false)


func _look_ahead_at(animation: StringName) -> void:
	_animations.assigned_animation = animation
	_animations.seek(0.0, true)


func _sway() -> void:
	var swing: float = sin(TAU * walked_time / SWAY_PERIOD) * _sway_strength
	rotation_degrees = -SWAY_DEGREES * swing
	position.y = _rest_height + BOB_HEIGHT * absf(swing)
	light.position.x = -maxf(LIGHT_SWAY_START, walked_time * LIGHT_SWAY_PER_SECOND) * swing
