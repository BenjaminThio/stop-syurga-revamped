class_name Bomb
extends HitBox
## Blinks when it is shot, then fires a laser cross.

const BLINKS: int = 2
const BLINK_TIME: float = 0.0435
const LASER_TIME: float = 0.3

@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _lasers: HitBox = $Lasers


func _ready() -> void:
	shot.connect(_ignite)
	_lasers.hide()


func _ignite() -> void:
	stops_bullets = false
	pin()
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i: int in BLINKS:
		tween.tween_callback(Audio.play.bind(&"prebomb"))
		tween.tween_property(_sprite, ^"frame", 1, 0.0)
		tween.tween_interval(BLINK_TIME)
		tween.tween_property(_sprite, ^"frame", 0, 0.0)
		tween.tween_interval(BLINK_TIME)
	tween.tween_callback(_explode)
	tween.tween_property(_lasers, ^"modulate:a", 0.0, LASER_TIME)
	tween.tween_callback(queue_free)


func _explode() -> void:
	hurts = false
	_sprite.hide()
	_lasers.show()
	_lasers.hurts = true
	Audio.play(&"bomb")
	Burst.spawn(self, Color(1.0, 0.7, 0.3))
	BattleCamera.shake_current(self, 6.0, 0.25)
