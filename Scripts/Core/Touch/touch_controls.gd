extends Node
## Autoload `Touch`. A direction pad and buttons for phones and tablets.
##
## They appear on a phone, or as soon as somebody touches the screen, and disappear when a key of
## the game is pressed. They send the same actions as the keyboard, so no other script has to know
## about them.

signal active_changed

const LAYER: PackedScene = preload("res://Instances/Core/touch_controls.tscn")
## What the hints of the game call the buttons.
const LABELS: Dictionary[StringName, String] = {
	&"accept": "Z",
	&"cancel": "X",
	&"flashlight": "F",
	&"up": "UP",
	&"down": "DOWN",
	&"left": "LEFT",
	&"right": "RIGHT",
}
## Radius of the pad as a part of the shorter side of the screen, and at most in density
## independent pixels (160 of them are one inch). A tablet is larger than a phone, a thumb is not.
const PAD_SIZE: float = 0.215
const MAXIMUM_PAD_SIZE: float = 92.0
const MARGIN: float = 20.0

var is_active: bool = false
## Hides the controls for a moment, where a tap anywhere is enough.
var is_suspended: bool = false:
	set(value):
		is_suspended = value
		_let_go_of_everything()
		_layer.visible = is_active and not is_suspended
## The whole screen in game coordinates, including the space around the picture.
var area: Rect2:
	get:
		return screen_fit.area

## Which finger holds which control.
var _fingers: Dictionary[int, TouchTarget] = {}
var _is_mouse_swallowed: bool = false

var _layer: CanvasLayer = LAYER.instantiate()

@onready var screen_fit: ScreenFit = _layer.get_node(^"ScreenFit")
@onready var _pad: DirectionPad = _layer.get_node(^"Pad")
@onready var _confirm: TouchButton = _layer.get_node(^"Confirm")
@onready var _cancel: TouchButton = _layer.get_node(^"Cancel")
@onready var _flashlight: TouchButton = _layer.get_node(^"Flashlight")
@onready var _targets: Array[TouchTarget] = [_pad, _confirm, _cancel, _flashlight]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer.hide()
	add_child(_layer)
	_flashlight.hide()
	screen_fit.changed.connect(_arrange)
	if is_phone():
		_set_active(true)


func is_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


## How far the controls reach into the picture from the left or right. 0 when they are beside or
## below it.
func covered_side() -> float:
	if not _is_beside_picture():
		return 0.0
	return maxf(covered_left(), ScreenFit.GAME_SIZE.x - (_confirm.position.x - _confirm.radius))


## How far the direction pad reaches into the picture from the left.
func covered_left() -> float:
	return maxf(_pad.position.x + _pad.radius, 0.0) if _is_beside_picture() else 0.0


## On a screen that is higher than the picture, the controls are below it.
func _is_beside_picture() -> bool:
	return is_active and _pad.position.y - _pad.radius < ScreenFit.GAME_SIZE.y


func _notification(what: int) -> void:
	# The system does not report fingers that are lifted while another app is in front.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_let_go_of_everything()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		_on_emulated_mouse(event as InputEventMouse)
	elif is_active and event is InputEventKey and _is_game_key(event):
		_set_active(false)


## The button for the light is only there when there is a light.
func show_flashlight_button(is_shown: bool) -> void:
	_flashlight.visible = is_shown
	if not is_shown:
		_let_go(_flashlight)


func _on_touch(touch: InputEventScreenTouch) -> void:
	if not is_active:
		# The picture moves now, so this touch does not mean what it meant a moment ago.
		if touch.pressed:
			_set_active(true)
		return
	if touch.pressed:
		var target: TouchTarget = _target_at(touch.position)
		if target == null:
			return
		if target == _pad:
			# Only one finger steers. The newest one, in case the end of the other one was lost.
			_let_go(_pad)
		_fingers[touch.index] = target
		target.hold(touch.position)
	elif _fingers.has(touch.index):
		var target: TouchTarget = _fingers[touch.index]
		_fingers.erase(touch.index)
		if not _fingers.values().has(target):
			target.let_go()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_drag(drag: InputEventScreenDrag) -> void:
	if not _fingers.has(drag.index):
		return
	get_viewport().set_input_as_handled()
	var target: TouchTarget = _fingers[drag.index]
	# A thumb rolls from one button to the next without being lifted.
	var next: TouchTarget = _target_at(drag.position)
	if target is TouchButton and next is TouchButton and next != target:
		_fingers[drag.index] = next
		if not _fingers.values().has(target):
			target.let_go()
		target = next
	target.hold(drag.position)


## Godot also reports the first finger as a mouse, which would click on whatever is below a control.
func _on_emulated_mouse(event: InputEventMouse) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		_is_mouse_swallowed = is_active and _target_at(event.position) != null
	if _is_mouse_swallowed:
		get_viewport().set_input_as_handled()


func _target_at(point: Vector2) -> TouchTarget:
	var nearest: TouchTarget = null
	for target: TouchTarget in _targets:
		if target.is_hit(point) and (nearest == null
				or target.position.distance_to(point) / target.radius < nearest.position.distance_to(point) / nearest.radius):
			nearest = target
	return nearest


func _is_game_key(key: InputEvent) -> bool:
	return Controls.actions().any(func(action: StringName) -> bool: return key.is_action(action))


func _set_active(is_now_active: bool) -> void:
	if is_active == is_now_active:
		return
	is_active = is_now_active
	_let_go_of_everything()
	_layer.visible = is_active and not is_suspended
	screen_fit.is_enabled = is_active
	_arrange()
	active_changed.emit()


func _let_go(target: TouchTarget) -> void:
	for finger: int in _fingers.keys():
		if _fingers[finger] == target:
			_fingers.erase(finger)
	target.let_go()


func _let_go_of_everything() -> void:
	_fingers.clear()
	for target: TouchTarget in _targets:
		target.let_go()


## Pad in the lower left corner, buttons in the lower right corner.
func _arrange() -> void:
	if not is_active:
		return
	var screen: Rect2 = _safe_area()
	var pad_radius: float = minf(minf(area.size.x, area.size.y) * PAD_SIZE, MAXIMUM_PAD_SIZE * _pixels_per_dp())
	var space_below: float = (pad_radius + MARGIN) * 2.0
	if not is_equal_approx(space_below, screen_fit.space_below):
		screen_fit.space_below = space_below
		screen_fit.update()
		screen = _safe_area()
	var height: float = screen.end.y - MARGIN - pad_radius
	_pad.radius = pad_radius
	_pad.position = Vector2(screen.position.x + MARGIN + pad_radius, height)
	var button_radius: float = pad_radius * 0.5
	var middle: Vector2 = Vector2(screen.end.x - MARGIN - button_radius * 2.2, height)
	for button: TouchButton in [_confirm, _cancel, _flashlight] as Array[TouchButton]:
		button.radius = button_radius
	_confirm.position = middle + Vector2(-1.2, 0.7) * button_radius
	_cancel.position = middle + Vector2(1.2, -0.7) * button_radius
	_flashlight.radius = button_radius * 0.75
	_flashlight.position = middle + Vector2(-1.2, -1.9) * button_radius


## Without the parts that are covered by a camera or by round corners.
func _safe_area() -> Rect2:
	if not OS.has_feature("mobile"):
		return area
	var window_size: Vector2 = get_tree().root.size
	var safe: Rect2 = DisplayServer.get_display_safe_area()
	var scale: Vector2 = area.size / window_size
	return Rect2(area.position + safe.position * scale, safe.size * scale).intersection(area)


func _pixels_per_dp() -> float:
	var density: float = DisplayServer.screen_get_scale()
	if OS.has_feature("android"):
		# There the function above returns less, so that windows of the editor fit on a phone.
		density = DisplayServer.screen_get_dpi() / 160.0
	return density * area.size.x / get_tree().root.size.x
