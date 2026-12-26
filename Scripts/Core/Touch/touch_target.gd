@abstract
class_name TouchTarget
extends Node2D
## Something round on the screen that fingers can hold down. The autoload `Touch` decides which finger
## holds what.

## The grey pictures in `Sprites/Touch` can be seen in front of black and in front of white.
const IDLE_COLOR: Color = Color(0.05, 0.05, 0.05, 0.7)
const HELD_COLOR: Color = Color(1.0, 1.0, 0.0, 0.95)

## Distance from the middle to the edge.
var radius: float = 100.0:
	set(value):
		radius = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## A finger is on it, or has moved while holding it.
@abstract func hold(point: Vector2) -> void


## No finger is on it any more.
@abstract func let_go() -> void


## Fingers are not precise, so the edge is a bit further out than it looks.
func is_hit(point: Vector2) -> bool:
	return is_visible_in_tree() and position.distance_to(point) <= radius * 1.35


## Behaves exactly like a key. Scripts that want to know more can look at the [param marks].
func _send(action: StringName, is_pressed: bool, marks: Array = []) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = is_pressed
	for mark: StringName in marks:
		event.set_meta(mark, true)
	Input.parse_input_event(event)
