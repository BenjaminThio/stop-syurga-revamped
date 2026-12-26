class_name Flashlight
extends Sprite2D
## The flashlight of the player: the round spot on the wall, and how bright it makes everything.

signal switched

## Opacities at the start (x) and at the end (y) of the walk. Nearer things are brighter.
const SPOT_OPACITY: Vector2 = Vector2(0.196, 0.5)
const LIT_OPACITY: Vector2 = Vector2(0.196, 1.0)
const UNLIT_OPACITY: Vector2 = Vector2(0.118, 0.275)
const EYE_ADAPTATION_TIME: float = 0.3

@export var shadow: Sprite2D
## What the light falls on.
@export var obstacles: Sprite2D
## Closes in around the player while the light is off.
@export var darkness: Sprite2D

## From 0 (far away) to 1 (right in front of the player).
var nearness: float = 0.0:
	set(value):
		nearness = value
		_update_brightness()

var _is_on: bool = false
var _darkness_tween: Tween


func _ready() -> void:
	Touch.show_flashlight_button(true)
	_show_light()


func _exit_tree() -> void:
	Touch.show_flashlight_button(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"flashlight"):
		get_viewport().set_input_as_handled()
		_switch(not _is_on)


## Switches the light off for good.
func disable() -> void:
	set_process_unhandled_input(false)
	Touch.show_flashlight_button(false)
	if _is_on:
		_switch(false)


## Takes away the light and everything it could shine on.
func remove() -> void:
	disable()
	for sprite: Sprite2D in [self, shadow, obstacles, darkness] as Array[Sprite2D]:
		sprite.hide()


func _switch(is_now_on: bool) -> void:
	_is_on = is_now_on
	Audio.play(&"flashlight_on" if _is_on else &"flashlight_off")
	_show_light()
	_fade_darkness()
	switched.emit()


func _show_light() -> void:
	visible = _is_on
	shadow.visible = _is_on
	_update_brightness()


func _update_brightness() -> void:
	var opacity: Vector2 = LIT_OPACITY if _is_on else UNLIT_OPACITY
	self_modulate.a = lerpf(SPOT_OPACITY.x, SPOT_OPACITY.y, nearness)
	obstacles.self_modulate.a = lerpf(opacity.x, opacity.y, nearness)


func _fade_darkness() -> void:
	if _darkness_tween != null:
		_darkness_tween.kill()
	_darkness_tween = create_tween()
	_darkness_tween.tween_property(darkness, ^"modulate:a", 0.0 if _is_on else 1.0, EYE_ADAPTATION_TIME)
