@tool
class_name Bone
extends HitBox
## A bone of any length. Only the shaft is stretched, the ends keep their shape.

const SHAFT: Texture2D = preload("res://Sprites/Bones/Bone Center.png")
## The names of the two pictures are swapped: "bottom" has its notch at the top edge.
const TOP: Texture2D = preload("res://Sprites/Bones/epiphysis_bottom.png")
const BOTTOM: Texture2D = preload("res://Sprites/Bones/epiphysis_top.png")
const END_SCALE: float = 1.33

## Length of the shaft in pixels.
@export var length: float = 16.0:
	set(value):
		length = value
		queue_redraw()
@export var width: float = 8.0:
	set(value):
		width = value
		queue_redraw()


func _ready() -> void:
	# Every bone needs its own shape because every bone has its own length.
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(width, length + _end_size().y * 2.0)
	var collision: CollisionShape2D = CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)


func _draw() -> void:
	var end: Vector2 = _end_size()
	draw_texture_rect(SHAFT, Rect2(-width / 2.0, -length / 2.0, width, length), false)
	draw_texture_rect(TOP, Rect2(-end.x / 2.0, -length / 2.0 - end.y, end.x, end.y), false)
	draw_texture_rect(BOTTOM, Rect2(-end.x / 2.0, length / 2.0, end.x, end.y), false)


func _end_size() -> Vector2:
	return TOP.get_size() * END_SCALE
