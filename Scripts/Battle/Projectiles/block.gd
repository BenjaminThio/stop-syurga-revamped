class_name Block
extends HitBox
## Bursts when it is shot.

const BURST_TIME: float = 0.4
const BURST_SCALE: Vector2 = Vector2(2.0, 2.0)


func _ready() -> void:
	shot.connect(_burst)


func _burst() -> void:
	hurts = false
	stops_bullets = false
	pin()
	Audio.play(&"burst")
	Burst.spawn(self, Color.WHITE)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, ^"scale", BURST_SCALE, BURST_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.tween_property(self, ^"modulate:a", 0.0, BURST_TIME)
	tween.chain().tween_callback(queue_free)
