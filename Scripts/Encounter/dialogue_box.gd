class_name DialogueBox
extends NinePatchRect
## The box at the bottom of the screen. It types what somebody says, and can ask a question.

const GROW_TIME: float = 0.15
const VILLAIN_VOICE: StringName = &"txt_yifan"
const SECONDS_PER_OPTION_CHARACTER: float = 0.05
const PAUSE_AFTER_OPTION: float = 0.5

## Where the text starts once the portrait of the speaker is visible.
@export var text_left_of_speaker: float = 208.0

@onready var _speaker: AnimatedSprite2D = $Speaker
@onready var _star: Label = $Star
@onready var _text: Typewriter = $Text
@onready var _choices: Control = $Choices
@onready var _menu: ChoiceMenu = $ChoiceMenu
@onready var _smallest_height: float = size.y


func _ready() -> void:
	hide()
	_choices.hide()
	_text.finished.connect(_speaker.stop)


## From now on it is known who is talking.
func show_speaker() -> void:
	_speaker.show()
	_star.hide()
	_text.offset_left = text_left_of_speaker
	_text.voice = VILLAIN_VOICE


## Opens the box and types the pages one after the other. Each one waits for the player.
func say(pages: PackedStringArray) -> void:
	show()
	for page: String in pages:
		_make_room_for(page)
		_speaker.play()
		await _text.say([page])
	_text.clear()


## Lets the player choose, and returns the position of the chosen option.
func ask() -> int:
	_star.hide()
	_choices.show()
	await _type_options()
	_menu.activate()
	var answer: int = await _menu.chosen
	_menu.deactivate()
	_choices.hide()
	return answer


func close() -> void:
	hide()


## Long pages need more than three lines. The box then grows upwards instead of cutting them off.
func _make_room_for(page: String) -> void:
	_text.text = page
	var text_height: float = _text.get_line_count() * _text.get_line_height()
	var needed_height: float = maxf(_smallest_height, text_height + _text.offset_top * 2.0)
	if not is_equal_approx(needed_height, size.y):
		create_tween().tween_property(self, ^"offset_top", offset_bottom - needed_height, GROW_TIME)


func _type_options() -> void:
	var tween: Tween = create_tween()
	for option: Label in _menu.options:
		option.visible_characters = 0
		var length: int = option.get_total_character_count()
		tween.tween_callback(Audio.play.bind(_text.voice))
		tween.tween_property(option, ^"visible_characters", length, length * SECONDS_PER_OPTION_CHARACTER)
		tween.tween_interval(PAUSE_AFTER_OPTION)
	await tween.finished
