class_name BattleBox
extends NinePatchRect
## The white frame. Its walls keep the soul inside, whatever its size.
##
## The walls are four rectangles which are moved whenever the frame changes. A single polygon would
## have to be rebuilt instead, and since Godot 4.7 writing to `polygon[i]` changes only a copy.

const MENU_AREA: Rect2 = Rect2(192.0, 336.0, 768.0, 192.0)
const RESIZE_TIME: float = 0.5
## Thickness of the drawn frame.
const BORDER: float = 8.0
## The walls reach far outwards so that nothing fast can slip through them.
const WALL_THICKNESS: float = 80.0
const WEB_COUNT: int = 3
const WEB_GAP: float = 48.0
const WEB_COLOR: Color = Color(0.5, 0.0, 0.5)
const WEB_THICKNESS: float = 2.0

var _tween: Tween

@onready var recorder: RecorderSign = $SignCorner/RecorderSign
## Parent for attacks which must not be visible outside of the frame.
@onready var content: Node2D = $Clip/Content
@onready var _webs: Control = $Webs
@onready var _left: CollisionShape2D = $Walls/Left
@onready var _right: CollisionShape2D = $Walls/Right
@onready var _top: CollisionShape2D = $Walls/Top
@onready var _bottom: CollisionShape2D = $Walls/Bottom


func _ready() -> void:
	resized.connect(_update_walls)
	_webs.modulate.a = 0.0
	for web: int in WEB_COUNT:
		_webs.add_child(_create_web(web))
	_update_walls()


## Await it to continue when the frame has arrived.
func change_area(area: Rect2, duration: float = RESIZE_TIME) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, ^"position", area.position, duration)
	_tween.tween_property(self, ^"size", area.size, duration)
	await _tween.finished


func center() -> Vector2:
	return position + size / 2.0


func show_webs() -> void:
	create_tween().tween_property(_webs, ^"modulate:a", 1.0, 0.15)


func hide_webs() -> void:
	if _webs.modulate.a > 0.0:
		create_tween().tween_property(_webs, ^"modulate:a", 0.0, 0.15)


## Height of a web in battle coordinates.
func web_y(web: int) -> float:
	return position.y + WEB_GAP * (web + 1)


func _create_web(web: int) -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.color = WEB_COLOR
	line.anchor_right = 1.0
	line.offset_top = WEB_GAP * (web + 1) - WEB_THICKNESS / 2.0
	line.offset_bottom = line.offset_top + WEB_THICKNESS
	return line


func _update_walls() -> void:
	var tall: Vector2 = Vector2(WALL_THICKNESS, size.y + WALL_THICKNESS * 2.0)
	var wide: Vector2 = Vector2(size.x + WALL_THICKNESS * 2.0, WALL_THICKNESS)
	var inset: float = WALL_THICKNESS / 2.0 - BORDER
	_place_wall(_left, tall, Vector2(-inset, size.y / 2.0))
	_place_wall(_right, tall, Vector2(size.x + inset, size.y / 2.0))
	_place_wall(_top, wide, Vector2(size.x / 2.0, -inset))
	_place_wall(_bottom, wide, Vector2(size.x / 2.0, size.y + inset))


func _place_wall(wall: CollisionShape2D, wall_size: Vector2, center_position: Vector2) -> void:
	(wall.shape as RectangleShape2D).size = wall_size
	wall.position = center_position
