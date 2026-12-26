class_name RedSpear
extends Spear
## Flies straight. Blue at first, red when it is the next one to arrive.

@onready var _sprite: AnimatedSprite2D = $Sprite


func mark_as_next() -> void:
	_sprite.frame = 1
