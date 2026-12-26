class_name MuseumVisitor
extends CharacterBody3D
## First person controls: walk, jump, look around with the mouse, double-tap forward to run.

const MOUSE_SENSITIVITY: float = 0.01
## A finger travels further than a mouse.
const TOUCH_SENSITIVITY: float = 0.006
const HIGHEST_VIEW_ANGLE: float = PI / 2.0

@export var walk_speed: float = 2.0
@export var run_speed: float = 4.0
@export var jump_velocity: float = 4.0
## Two taps within this many seconds start running.
@export var double_tap_time: float = 0.25

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _is_running: bool = false
var _time_since_tap: float = INF
## The finger that looks around, or -1. The others may walk meanwhile.
var _looking_finger: int = -1
var _finger_position: Vector2

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera3D


func _ready() -> void:
	# A phone has no mouse, and its browser reports an error when it should capture one.
	if not Touch.is_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	elif event is InputEventMouseButton:
		# Browsers only allow capturing the mouse after a click.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((event as InputEventMouseMotion).relative * MOUSE_SENSITIVITY)
	elif event.is_action_pressed(&"up"):
		_is_running = _time_since_tap <= double_tap_time
		_time_since_tap = 0.0
	elif event.is_action_released(&"up"):
		_is_running = false


func _physics_process(delta: float) -> void:
	_time_since_tap += delta
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_pressed(&"jump") or Input.is_action_pressed(&"accept"):
		velocity.y = jump_velocity
	var input: Vector2 = Input.get_vector(&"left", &"right", &"up", &"down")
	var movement: Vector3 = _head.basis * Vector3(input.x, 0.0, input.y) * (run_speed if _is_running else walk_speed)
	velocity.x = movement.x
	velocity.z = movement.z
	move_and_slide()


func _on_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed and _looking_finger == -1:
		_looking_finger = touch.index
		_finger_position = touch.position
	elif not touch.pressed and touch.index == _looking_finger:
		_looking_finger = -1


## Measures the way itself. With several fingers `relative` is wrong in Godot's web version: it is the
## distance to the place of another finger.
func _on_drag(drag: InputEventScreenDrag) -> void:
	if drag.index == _looking_finger:
		_look((drag.position - _finger_position) * TOUCH_SENSITIVITY)
		_finger_position = drag.position


## [param angles] in radians: sideways and up or down.
func _look(angles: Vector2) -> void:
	_head.rotate_y(-angles.x)
	_camera.rotation.x = clampf(_camera.rotation.x - angles.y, -HIGHEST_VIEW_ANGLE, HIGHEST_VIEW_ANGLE)
