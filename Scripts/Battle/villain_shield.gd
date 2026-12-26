class_name VillainShield
extends HitBox
## Swallows the soul's bullets. Becomes visible when it is hit and flickers out faster and faster.

const APPEAR_TIME: float = 0.5
const HOLD_TIME: float = 1.5
const BLINKS: int = 10
const FIRST_BLINK_TIME: float = 0.4
const LAST_BLINK_TIME: float = 0.1

var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0
	shot.connect(_light_up)


func _apply_kind() -> void:
	pass


func _light_up() -> void:
	Audio.play(&"shield_activated")
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"modulate:a", 1.0, APPEAR_TIME)
	_tween.tween_interval(HOLD_TIME)
	for blink: int in BLINKS:
		var time: float = lerpf(FIRST_BLINK_TIME, LAST_BLINK_TIME, blink / float(BLINKS - 1))
		_tween.tween_property(self, ^"modulate:a", 0.0, time)
		if blink < BLINKS - 1:
			_tween.tween_property(self, ^"modulate:a", 1.0, time)
