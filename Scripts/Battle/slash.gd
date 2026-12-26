class_name Slash
extends AnimatedSprite2D
## The cut of the player's weapon. Emits `animation_finished` and disappears.


func _ready() -> void:
	rotation = randf() * TAU
	animation_finished.connect(queue_free)
	play(&"slay")
	Audio.play(&"slay")
