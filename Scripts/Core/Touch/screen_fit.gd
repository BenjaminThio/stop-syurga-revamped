class_name ScreenFit
extends CanvasLayer
## Makes room for the touch controls beside the picture, or below it on an upright phone.
##
## Normally the window shows the picture with black bars around it, and nothing can be drawn on the
## bars. While this is [member is_enabled] the viewport grows to the shape of the screen instead, and
## everything moves so that the picture stays in the middle. The scenes do not notice: (0, 0) is
## still the corner of the picture and the picture is still [constant GAME_SIZE] large.

## Also sent when only the resolution is different, because the controls have a size in centimetres.
signal changed

## The size every scene is made for. The same as in the project settings.
const GAME_SIZE: Vector2 = Vector2(1152.0, 648.0)

var is_enabled: bool = false:
	set(value):
		is_enabled = value
		update()
## Height that should stay free below the picture, if there is any space left.
var space_below: float = 0.0
## The whole screen in game coordinates. Its corner is negative when there is space around the picture.
var area: Rect2 = Rect2(Vector2.ZERO, GAME_SIZE)

@onready var _covers: Node2D = $Covers


func _ready() -> void:
	get_tree().root.size_changed.connect(update)
	get_tree().scene_changed.connect(_on_scene_changed)
	_covers.draw.connect(_draw_covers)


## The signal above is not sent when the window keeps its shape and only gets more pixels.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED and is_node_ready():
		update.call_deferred()


func update() -> void:
	var root: Window = get_tree().root
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if is_enabled else Window.CONTENT_SCALE_ASPECT_KEEP
	var size: Vector2 = root.get_visible_rect().size if is_enabled else GAME_SIZE
	var free: Vector2 = size - GAME_SIZE
	var corner: Vector2 = Vector2(free.x / 2.0, clampf((free.y - space_below) / 2.0, 0.0, maxf(free.y, 0.0))).round()
	# Unlike `canvas_transform` this one also moves the CanvasLayers, and no camera overwrites it.
	root.global_canvas_transform = Transform2D(0.0, corner)
	area = Rect2(-corner, size)
	_covers.queue_redraw()
	changed.emit()


## Bullets fly in from outside the picture. The covers hide them as the black bars would.
func _draw_covers() -> void:
	var end: Vector2 = area.end
	_covers.draw_rect(Rect2(area.position, Vector2(-area.position.x, area.size.y)), Color.BLACK)
	_covers.draw_rect(Rect2(GAME_SIZE.x, area.position.y, end.x - GAME_SIZE.x, area.size.y), Color.BLACK)
	_covers.draw_rect(Rect2(area.position, Vector2(area.size.x, -area.position.y)), Color.BLACK)
	_covers.draw_rect(Rect2(area.position.x, GAME_SIZE.y, area.size.x, end.y - GAME_SIZE.y), Color.BLACK)


## A 3D scene fills the whole screen by itself.
func _on_scene_changed() -> void:
	visible = get_viewport().get_camera_3d() == null
