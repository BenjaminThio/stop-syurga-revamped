class_name TouchButton
extends TouchTarget
## A round button with a letter, for one action.

const PICTURE: Texture2D = preload("res://Sprites/Touch/button.png")

@export var action: StringName
@export var letter: String
@export var font: Font

var _is_held: bool = false


func hold(_point: Vector2) -> void:
	_set_held(true)


func let_go() -> void:
	_set_held(false)


func _set_held(is_held: bool) -> void:
	if is_held == _is_held:
		return
	_is_held = is_held
	_send(action, is_held)
	queue_redraw()


func _draw() -> void:
	var color: Color = HELD_COLOR if _is_held else IDLE_COLOR
	draw_texture_rect(PICTURE, Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)
	var font_size: int = roundi(radius * 1.2)
	var baseline: float = (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(font, Vector2(-radius, baseline), letter, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, font_size, color)
