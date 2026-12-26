class_name RisingSpear
extends HitBox
## Peeks out of the floor as a warning and then shoots up.

const PEEK_TIME: float = 0.4
const WARNING_TIME: float = 0.5
const RISE_TIME: float = 0.2
const FADE_TIME: float = 0.5
const RISE_DISTANCE: float = 67.0
const HIDDEN_DEPTH: float = 24.0


func _ready() -> void:
	modulate.a = 0.0
	var floor_y: float = position.y
	position.y += HIDDEN_DEPTH
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, ^"position:y", floor_y, PEEK_TIME)
	tween.parallel().tween_property(self, ^"modulate:a", 1.0, PEEK_TIME)
	tween.tween_callback(Audio.play.bind(&"spearappear"))
	tween.tween_interval(WARNING_TIME)
	tween.tween_property(self, ^"position:y", floor_y - RISE_DISTANCE, RISE_TIME)
	tween.tween_callback(Audio.play.bind(&"spearrise"))
	tween.tween_property(self, ^"modulate:a", 0.6, FADE_TIME * 0.4)
	tween.tween_property(self, ^"hurts", false, 0.0)
	tween.tween_property(self, ^"modulate:a", 0.0, FADE_TIME * 0.6)
	tween.tween_callback(queue_free)
