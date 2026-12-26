class_name DirectionPad
extends TouchTarget
## One round touch area for eight directions. The cross in it is only a picture.
##
## The place of the finger is compared with the middle: too close means nothing, otherwise the circle
## is divided into eight equal parts. In the four slanted ones two directions are held at once.

const PICTURE: Texture2D = preload("res://Sprites/Touch/pad.png")
const ARROW: Texture2D = preload("res://Sprites/Touch/arrow.png")
## The actions of the eight parts, clockwise from the right, as `Vector2.angle()` counts.
const SECTORS: Array[Array] = [
	[&"right"], [&"right", &"down"], [&"down"], [&"down", &"left"],
	[&"left"], [&"left", &"up"], [&"up"], [&"up", &"right"],
]
const SECTOR_ANGLE: float = TAU / 8.0
const DIRECTIONS: Dictionary[StringName, Vector2] = {
	&"up": Vector2.UP,
	&"right": Vector2.RIGHT,
	&"down": Vector2.DOWN,
	&"left": Vector2.LEFT,
}
## Nothing is held this close to the middle, as a part of the radius.
const DEAD_ZONE: float = 0.2
## A finger that is already holding something has to come this close.
const DEAD_ZONE_WHEN_HELD: float = 0.15
## The finger has to go this far past a border to change the part. Otherwise a trembling thumb would
## press and release again and again, and a soul would jump twice.
const STICKY_ANGLE: float = deg_to_rad(6.0)
## Middle of the arrows, as a part of the radius.
const ARROW_DISTANCE: float = 0.56
const NOTHING: int = -1
## Marks the direction that is further away when a finger lands between two of them.
const MINOR: StringName = &"is_minor_direction"
## Marks a release because of a lifted finger, and not because it slid on to another part.
const LIFTED: StringName = &"is_lifted"

## Position in [constant SECTORS], or [constant NOTHING].
var _sector: int = NOTHING


## For menus and the shield, which need exactly one direction: a finger that lands between two of
## them presses both, but means the nearer one.
static func is_minor(event: InputEvent) -> bool:
	return event.has_meta(MINOR)


## The directions of a slanted part are released one after the other. Whoever looks at what is still
## held after a release must not take the second one for a new decision of the player.
static func is_lifted(event: InputEvent) -> bool:
	return event.has_meta(LIFTED)


func hold(point: Vector2) -> void:
	var offset: Vector2 = point - position
	_change_sector(_sector_at(offset), offset)


func let_go() -> void:
	_change_sector(NOTHING)


## Exactly the circle that can be seen. A finger that has started in it may leave it.
func is_hit(point: Vector2) -> bool:
	return is_visible_in_tree() and position.distance_to(point) <= radius


func _sector_at(offset: Vector2) -> int:
	if offset.length() < radius * (DEAD_ZONE if _sector == NOTHING else DEAD_ZONE_WHEN_HELD):
		return NOTHING
	var angle: float = offset.angle()
	if _sector != NOTHING and absf(angle_difference(_sector * SECTOR_ANGLE, angle)) <= SECTOR_ANGLE / 2.0 + STICKY_ANGLE:
		return _sector
	return posmod(roundi(angle / SECTOR_ANGLE), SECTORS.size())


## Directions that are in both parts stay held without an interruption. Lets go first, so that menus
## and the shield always see the newest direction last.
func _change_sector(sector: int, offset: Vector2 = Vector2.ZERO) -> void:
	if sector == _sector:
		return
	var previous: Array = _actions_of(_sector)
	var wanted: Array = _actions_of(sector)
	_sector = sector
	queue_redraw()
	for action: StringName in previous:
		if not wanted.has(action):
			_send(action, false, [LIFTED] if sector == NOTHING else [])
	var added: Array = wanted.filter(func(action: StringName) -> bool: return not previous.has(action))
	for action: StringName in added:
		var is_further: Callable = func(other: StringName) -> bool:
			return DIRECTIONS[other].dot(offset) > DIRECTIONS[action].dot(offset)
		_send(action, true, [MINOR] if added.any(is_further) else [])


func _actions_of(sector: int) -> Array:
	return [] if sector == NOTHING else SECTORS[sector]


func _draw() -> void:
	draw_texture_rect(PICTURE, Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)
	var pixel: float = radius * 2.0 / PICTURE.get_width()
	var arrow: Rect2 = Rect2(-ARROW.get_size() / 2.0 * pixel, ARROW.get_size() * pixel)
	for action: StringName in DIRECTIONS:
		var direction: Vector2 = DIRECTIONS[action]
		draw_set_transform(direction * radius * ARROW_DISTANCE, Vector2.UP.angle_to(direction))
		draw_texture_rect(ARROW, arrow, false, HELD_COLOR if _actions_of(_sector).has(action) else IDLE_COLOR)
