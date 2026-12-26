class_name LedSign
extends HBoxContainer
## A word made of separate letters, which can light up in one colour or let colours run through it
## like an LED sign.

@export var text_key: StringName = &"UI_EXIT"
## The look of one letter. Its root is a [Label].
@export var letter_scene: PackedScene
@export var normal_color: Color = Color.WHITE
## The word may have more letters than there are colours. They simply repeat.
@export var running_colors: Array[Color] = []
@export var seconds_per_step: float = 0.5

var _letters: Array[Label] = []
var _tween: Tween


func _ready() -> void:
	for character: String in Lang.text(text_key):
		var letter: Label = letter_scene.instantiate()
		letter.text = character
		add_child(letter)
		_letters.append(letter)
	switch_off()


func switch_off() -> void:
	show_color(normal_color)


func show_color(color: Color) -> void:
	_stop()
	for letter: Label in _letters:
		_paint(letter, color)


func run() -> void:
	_stop()
	_tween = create_tween().set_loops()
	for step: int in running_colors.size():
		_tween.tween_callback(_paint_step.bind(step))
		_tween.tween_interval(seconds_per_step)


func _stop() -> void:
	if _tween != null:
		_tween.kill()


func _paint_step(step: int) -> void:
	for position_in_word: int in _letters.size():
		_paint(_letters[position_in_word], running_colors[(position_in_word + step) % running_colors.size()])


func _paint(letter: Label, color: Color) -> void:
	letter.add_theme_color_override(&"font_color", color)
