class_name DamageMeter
extends Node2D
## A slider runs across the meter. The closer to the middle it is stopped, the harder the hit.

## [param accuracy] is 0 at the edge and 1 in the middle.
signal stopped(accuracy: float)
signal missed

const HALF_WIDTH: float = 366.0
const MIN_SPEED: float = 470.0
const MAX_SPEED: float = 500.0
## Stopping this close to the middle is a perfect hit. The slider moves 8 pixels per frame.
const PERFECT_DISTANCE: float = 6.0
const VANISH_TIME: float = 0.5
const VANISH_SCALE_X: float = 0.21

var _tween: Tween

@onready var _slider: AnimatedSprite2D = $Slider


func _ready() -> void:
	set_process_unhandled_input(false)
	var start: float = HALF_WIDTH if randf() < 0.5 else -HALF_WIDTH
	_slider.position.x = start
	_tween = create_tween()
	_tween.tween_callback(set_process_unhandled_input.bind(true))
	_tween.tween_property(_slider, ^"position:x", -start, HALF_WIDTH * 2.0 / randf_range(MIN_SPEED, MAX_SPEED))
	_tween.tween_callback(_on_end_reached)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"accept"):
		return
	get_viewport().set_input_as_handled()
	set_process_unhandled_input(false)
	_tween.kill()
	_slider.play(&"slider_flashing")
	var distance: float = absf(_slider.position.x)
	stopped.emit(1.0 if distance <= PERFECT_DISTANCE else 1.0 - distance / HALF_WIDTH)


## Folds up and frees itself. The caller does not have to wait.
func vanish() -> void:
	_slider.hide()
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, ^"scale:x", VANISH_SCALE_X, VANISH_TIME)
	tween.tween_property(self, ^"modulate:a", 0.0, VANISH_TIME)
	tween.chain().tween_callback(queue_free)


func _on_end_reached() -> void:
	set_process_unhandled_input(false)
	missed.emit()
