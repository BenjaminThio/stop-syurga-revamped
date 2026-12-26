class_name LoadingHeart
extends Sprite2D
## A beating heart for waits that cannot be avoided. The start picture of the engine (Project
## Settings > Boot Splash) shows the same heart in the middle of the picture, before any script runs.
##
## While the graphics driver compiles shaders the whole game stands still, and so does the heart. So
## show it first and wait two frames: then it is on the screen when everything stops.

const BEATS_PER_SECOND: float = 1.2
const SIZE: float = 2.0
const GROWTH: float = 0.25


func _init() -> void:
	texture = preload("res://Sprites/PlayerHeart/Default/000.png")
	# Not `Soul.COLORS`: that would load the parts of the battle before the first picture.
	modulate = Color.RED
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	if visible:
		var seconds: float = Time.get_ticks_msec() / 1000.0
		scale = Vector2.ONE * SIZE * (1.0 + GROWTH * absf(sin(seconds * PI * BEATS_PER_SECOND)))
