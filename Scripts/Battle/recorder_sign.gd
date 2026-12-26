class_name RecorderSign
extends AnimatedSprite2D
## The blinking play and rewind sign in the corner of the box.

const BLINK_TIME: float = 0.3

var _tween: Tween


func _ready() -> void:
	hide()


func show_play() -> void:
	_blink(0)


func show_rewind() -> void:
	_blink(1)


func turn_off() -> void:
	if _tween != null:
		_tween.kill()
	hide()


func _blink(sign_frame: int) -> void:
	turn_off()
	frame = sign_frame
	_tween = create_tween().set_loops()
	_tween.tween_callback(show)
	_tween.tween_interval(BLINK_TIME)
	_tween.tween_callback(hide)
	_tween.tween_interval(BLINK_TIME)
