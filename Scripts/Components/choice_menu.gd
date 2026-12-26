class_name ChoiceMenu
extends Node
## A keyboard menu made of labels: selection, wrapping, colours, sounds and an optional soul cursor.
##
## The labels can stand anywhere on the screen. Either drag existing ones into [member options], or
## set [member option_scene] and [member container] and call [method build] with a list of texts.
## The menu only reports what happened. What an option does is decided by whoever listens to
## [signal chosen].

signal chosen(index: int)
signal selection_changed(index: int)
signal cancelled
## The player moved past the side of a menu that does not wrap in that direction. Useful to turn a
## page, or to hand over to another menu.
signal edge_reached(direction: Vector2i)

const DIRECTIONS: Dictionary[StringName, Vector2i] = {
	&"up": Vector2i.UP,
	&"down": Vector2i.DOWN,
	&"left": Vector2i.LEFT,
	&"right": Vector2i.RIGHT,
}
const SLIDE_TIME: float = 0.1
const SQUASH_TIME: float = 0.18
const FLASH_TIME: float = 0.06
const FLASHES: int = 3

@export var options: Array[Label] = []
## Listen to the keyboard from the start. Otherwise call [method activate].
@export var starts_active: bool = true

@export_group("Movement")
@export_range(1, 8) var columns: int = 1
@export var wraps_vertically: bool = true
## Left and right follow the reading order. A menu with one column never moves sideways.
@export var wraps_horizontally: bool = true

@export_group("Built from texts")
## The look of one option. Its root is a [Label].
@export var option_scene: PackedScene
## Receives the labels made by [method build], usually a VBoxContainer or a GridContainer.
@export var container: Control

@export_group("Look")
@export var normal_color: Color = Color.WHITE
@export var highlight_color: Color = Color.YELLOW
@export var disabled_color: Color = Color(0.5, 0.5, 0.5)
## Slides to the selected option, for example the soul.
@export var cursor: Node2D
## Measured from the middle of the left side of the option.
@export var cursor_offset: Vector2 = Vector2(-25.0, 0.0)

@export_group("Sounds")
## Leave empty for silence.
@export var move_sound: StringName = &"squeak"
@export var select_sound: StringName = &"select"

## Optional: one colour for each option instead of [member highlight_color]. Also tints the cursor.
var option_colors: Array[Color] = []
var index: int = 0
var is_active: bool = false

var _disabled: Array[int] = []
## The smaller direction of a slanted tap on the direction pad, while the finger is still there.
var _skipped: StringName = &""
var _is_highlighted: bool = false
var _slide_tween: Tween
var _squash_tween: Tween
var _flash_tween: Tween

@onready var _cursor_scale: Vector2 = cursor.scale if cursor != null else Vector2.ONE


func _ready() -> void:
	set_process_unhandled_input(false)
	for option: Label in options:
		_prepare(option)
	if starts_active:
		activate()
	else:
		deactivate()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"accept"):
		get_viewport().set_input_as_handled()
		choose()
	elif event.is_action_pressed(&"cancel") and not cancelled.get_connections().is_empty():
		get_viewport().set_input_as_handled()
		cancelled.emit()
	else:
		for action: StringName in DIRECTIONS:
			if event.is_action_pressed(action):
				get_viewport().set_input_as_handled()
				if DirectionPad.is_minor(event):
					# A tap on the direction pad is never exactly straight, but it means one step.
					_skipped = action
				else:
					_move(DIRECTIONS[action])
				return
			if event.is_action_released(action):
				_on_released(action, DirectionPad.is_lifted(event))
				return


## The thumb landed on "down and right", which was a step down, and slides on to "right" now.
func _on_released(action: StringName, is_lifted: bool) -> void:
	if _skipped.is_empty():
		return
	var direction: Vector2i = DIRECTIONS[_skipped]
	var is_meant: bool = action != _skipped and not is_lifted and Input.is_action_pressed(_skipped)
	_skipped = &""
	if is_meant:
		_move(direction)


## Replaces the options by new labels, one for each text. A text can be a translation key.
func build(texts: PackedStringArray) -> void:
	for option: Label in options:
		container.remove_child(option)
		option.queue_free()
	var labels: Array[Label] = []
	for text: String in texts:
		var option: Label = option_scene.instantiate()
		option.text = text
		container.add_child(option)
		labels.append(option)
	set_options(labels)


## Uses other existing labels from now on, and starts again at the first one.
func set_options(labels: Array[Label]) -> void:
	options = labels
	_disabled.clear()
	index = 0
	for option: Label in options:
		_prepare(option)
	_refresh()


## Listens to the keyboard and shows the selection.
func activate() -> void:
	is_active = true
	_is_highlighted = true
	set_process_unhandled_input(true)
	_refresh()


## Ignores the keyboard and hides the selection.
func deactivate() -> void:
	freeze()
	_is_highlighted = false
	_refresh()


## Ignores the keyboard but keeps the selection visible, for example while a sound plays.
func freeze() -> void:
	is_active = false
	_skipped = &""
	set_process_unhandled_input(false)
	# From now on somebody else may move the cursor.
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.custom_step(SLIDE_TIME)
		_slide_tween.kill()


## Selects an option without a sound or an animation.
func select(new_index: int) -> void:
	index = clampi(new_index, 0, maxi(options.size() - 1, 0))
	_refresh()


## Same as pressing the accept key.
func choose() -> void:
	if not is_enabled(index):
		return
	_play(select_sound)
	_flash()
	chosen.emit(index)


## The selection skips disabled options.
func set_enabled(option_index: int, is_option_enabled: bool) -> void:
	_disabled.erase(option_index)
	if not is_option_enabled:
		_disabled.append(option_index)
	_refresh()


func is_enabled(option_index: int) -> bool:
	return option_index >= 0 and option_index < options.size() and not _disabled.has(option_index)


## Puts the cursor next to the selected option. Only needed after moving the whole menu.
func snap_cursor() -> void:
	_move_cursor(0.0)


func _prepare(option: Label) -> void:
	option.offset_transform_enabled = true
	var is_centered: bool = option.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
	option.offset_transform_pivot_ratio = Vector2(0.5 if is_centered else 0.0, 0.5)
	var on_moved: Callable = _on_option_moved.bind(option)
	if not option.item_rect_changed.is_connected(on_moved):
		option.item_rect_changed.connect(on_moved)


func _move(direction: Vector2i) -> void:
	var next: int = _find_next(direction)
	if next == index:
		edge_reached.emit(direction)
		return
	index = next
	_play(move_sound)
	_refresh(SLIDE_TIME)
	_squash()
	selection_changed.emit(index)


## The next enabled option in this direction, or the current one if there is none.
func _find_next(direction: Vector2i) -> int:
	var candidate: int = index
	for attempt: int in options.size():
		candidate = _step_sideways(candidate, direction.x) if direction.x != 0 else _step_vertically(candidate, direction.y)
		if candidate < 0:
			return index
		if is_enabled(candidate):
			return candidate
	return index


func _step_sideways(from: int, step: int) -> int:
	if columns == 1:
		return -1
	var column: int = from % columns + step
	var is_outside: bool = column < 0 or column >= columns or from + step >= options.size()
	return -1 if is_outside and not wraps_horizontally else posmod(from + step, options.size())


## Can return the empty cell at the end of an incomplete row. [method _find_next] then steps again.
func _step_vertically(from: int, step: int) -> int:
	var rows: int = ceili(options.size() / float(columns))
	var row: int = floori(from / float(columns)) + step
	if not wraps_vertically and (row < 0 or row >= rows):
		return -1
	return posmod(row, rows) * columns + from % columns


func _refresh(slide_time: float = 0.0) -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	for option_index: int in options.size():
		_paint(option_index, _color_of(option_index))
	if cursor != null:
		cursor.visible = _is_highlighted and not options.is_empty()
		if not option_colors.is_empty():
			cursor.self_modulate = _highlight_of(index)
		_move_cursor(slide_time)


func _color_of(option_index: int) -> Color:
	if _is_highlighted and option_index == index:
		return _highlight_of(option_index)
	return normal_color if is_enabled(option_index) else disabled_color


func _highlight_of(option_index: int) -> Color:
	return option_colors[option_index] if option_index < option_colors.size() else highlight_color


## Every change makes the label arrange its text again, so the others are left alone.
func _paint(option_index: int, color: Color) -> void:
	var option: Label = options[option_index]
	if not option.has_theme_color_override(&"font_color") or option.get_theme_color(&"font_color") != color:
		option.add_theme_color_override(&"font_color", color)


## Reads the position of the option again in every step, because a container may still be arranging
## its labels when the movement starts. Tweens run after containers, so the last step is always right.
func _move_cursor(duration: float) -> void:
	if cursor == null or options.is_empty():
		return
	if _slide_tween != null:
		_slide_tween.kill()
	_slide_tween = create_tween()
	_slide_tween.tween_method(_place_cursor.bind(cursor.global_position), 0.0, 1.0, duration) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _place_cursor(progress: float, start: Vector2) -> void:
	var option: Label = options[index]
	var target: Vector2 = option.global_position + Vector2(0.0, option.size.y / 2.0) + cursor_offset
	cursor.global_position = start.lerp(target, progress)


func _squash() -> void:
	if _squash_tween != null:
		_squash_tween.custom_step(SQUASH_TIME)
		_squash_tween.kill()
	_squash_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(options[index], ^"offset_transform_scale", Vector2.ONE, SQUASH_TIME).from(Vector2(1.05, 0.85))
	if cursor != null:
		_squash_tween.tween_property(cursor, ^"scale", _cursor_scale, SQUASH_TIME).from(_cursor_scale * Vector2(1.3, 0.7))


func _flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_tween = create_tween().set_loops(FLASHES)
	_flash_tween.tween_callback(_paint.bind(index, normal_color))
	_flash_tween.tween_interval(FLASH_TIME)
	_flash_tween.tween_callback(_paint.bind(index, _highlight_of(index)))
	_flash_tween.tween_interval(FLASH_TIME)


func _play(sound: StringName) -> void:
	if not sound.is_empty():
		Audio.play(sound)


func _on_option_moved(option: Label) -> void:
	var is_sliding: bool = _slide_tween != null and _slide_tween.is_running()
	if not is_sliding and not options.is_empty() and options[index] == option:
		snap_cursor()
