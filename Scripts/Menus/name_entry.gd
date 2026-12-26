class_name NameEntry
extends Control
## The player spells a name with a grid of letters, then confirms it.
##
## Three menus share the keyboard: the letters, the actions below them (quit, backspace, done), and
## the final question (no, yes). Only one of them listens at a time.

signal cancelled
signal confirmed(player_name: String)

enum Action { QUIT, BACKSPACE, DONE }
enum Answer { NO, YES }

const LETTER_SCENE: PackedScene = preload("res://Instances/Menus/letter.tscn")
const ALPHABET: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const COLUMNS: int = 7
## Moving down from a column of letters lands on this action, and moving up from an action on
## this column.
const ACTION_BELOW_COLUMN: Array[Action] = [
	Action.QUIT, Action.QUIT,
	Action.BACKSPACE, Action.BACKSPACE, Action.BACKSPACE,
	Action.DONE, Action.DONE,
]
const COLUMN_ABOVE_ACTION: Dictionary[Action, int] = { Action.QUIT: 0, Action.BACKSPACE: 2, Action.DONE: 5 }

const ZOOM_TIME: float = 4.5
const ZOOMED_POSITION: Vector2 = Vector2(380.0, 342.0)
const ZOOMED_SCALE: Vector2 = Vector2(2.288, 2.21)

const TREMBLE_INTERVAL: float = 0.03
const TREMBLE_DISTANCE: float = 0.5
const TREMBLE_ANGLE: float = 0.7

var _letters: Array[Label] = []
var _is_confirming: bool = false
var _is_tilting: bool = false
var _next_tremble_in: float = 0.0
var _zoom_tween: Tween

@onready var _title: LocalizedLabel = %Title
@onready var _keyboard: Control = %Keyboard
@onready var _upper_letters: GridContainer = %UpperLetters
@onready var _lower_letters: GridContainer = %LowerLetters
@onready var _name_label: Label = %NameLabel
## Carries the name label while it grows.
@onready var _name_holder: Node2D = %NameHolder
@onready var _small_position: Vector2 = _name_holder.position
@onready var _small_scale: Vector2 = _name_holder.scale
@onready var _answers: Control = %Answers
@onready var _letter_menu: ChoiceMenu = %LetterMenu
@onready var _action_menu: ChoiceMenu = %ActionMenu
@onready var _answer_menu: ChoiceMenu = %AnswerMenu


func _ready() -> void:
	_name_label.text = ""
	_add_letters(_upper_letters, ALPHABET)
	_add_letters(_lower_letters, ALPHABET.to_lower())
	_letter_menu.set_options(_letters)
	for index: int in _letters.size():
		_letter_menu.set_enabled(index, not _letters[index].text.is_empty())


func _process(delta: float) -> void:
	_next_tremble_in -= delta
	if _next_tremble_in > 0.0:
		return
	_next_tremble_in = TREMBLE_INTERVAL
	if _is_confirming:
		_tremble_name()
	else:
		for letter: Label in _letters:
			letter.offset_transform_position = _random_offset()


## The letters and the position of the selection are still there when the player comes back.
func open() -> void:
	show()
	set_process(true)
	Controls.way_back = _go_back
	if not _action_menu.is_active:
		_letter_menu.activate()


func close() -> void:
	hide()
	set_process(false)
	Controls.way_back = Callable()
	_letter_menu.deactivate()
	_action_menu.deactivate()


## Fills the last row with empty labels, so that both alphabets start in the first column.
func _add_letters(grid: GridContainer, alphabet: String) -> void:
	var cell_count: int = ceili(alphabet.length() / float(COLUMNS)) * COLUMNS
	for index: int in cell_count:
		var letter: Label = LETTER_SCENE.instantiate()
		letter.text = alphabet[index] if index < alphabet.length() else ""
		grid.add_child(letter)
		_letters.append(letter)


## A full name keeps its first letters and replaces the last one.
func _type(letter: String) -> void:
	_name_label.text = _name_label.text.left(PlayerProfile.MAX_NAME_LENGTH - 1) + letter


func _erase() -> void:
	if not _name_label.text.is_empty():
		_name_label.text = _name_label.text.left(-1)
		Audio.play(&"squeak")


func _ask_for_confirmation() -> void:
	_is_confirming = true
	_action_menu.deactivate()
	_title.text = "NAME_CONFIRM_TITLE"
	_keyboard.hide()
	_answers.show()
	_answer_menu.select(Answer.NO)
	_answer_menu.activate()
	_zoom_tween = create_tween().set_parallel()
	_zoom_tween.tween_property(_name_holder, ^"position", ZOOMED_POSITION, ZOOM_TIME)
	_zoom_tween.tween_property(_name_holder, ^"scale", ZOOMED_SCALE, ZOOM_TIME)


func _back_to_typing() -> void:
	_is_confirming = false
	_zoom_tween.kill()
	_name_holder.position = _small_position
	_name_holder.scale = _small_scale
	_name_label.offset_transform_position = Vector2.ZERO
	_name_label.offset_transform_rotation = 0.0
	_answer_menu.deactivate()
	_answers.hide()
	_keyboard.show()
	_title.text = "NAME_TITLE"
	_action_menu.activate()


func _go_back() -> void:
	if _is_confirming:
		Audio.play(&"squeak")
		_back_to_typing()
	else:
		cancelled.emit()


## Moves in one step and tilts in the next one.
func _tremble_name() -> void:
	_is_tilting = not _is_tilting
	_name_label.offset_transform_position = Vector2.ZERO if _is_tilting else _random_offset()
	_name_label.offset_transform_rotation = deg_to_rad(TREMBLE_ANGLE * _random_sign()) if _is_tilting else 0.0


func _random_offset() -> Vector2:
	return Vector2(_random_sign(), _random_sign()) * TREMBLE_DISTANCE


func _random_sign() -> float:
	return 1.0 if randf() < 0.5 else -1.0


func _on_letter_menu_chosen(index: int) -> void:
	_type(_letters[index].text)


## Up and down lead from the letters to the actions.
func _on_letter_menu_edge_reached(_direction: Vector2i) -> void:
	Audio.play(&"squeak")
	_letter_menu.deactivate()
	_action_menu.select(ACTION_BELOW_COLUMN[_letter_menu.index % COLUMNS])
	_action_menu.activate()


func _on_action_menu_chosen(action: Action) -> void:
	match action:
		Action.QUIT:
			cancelled.emit()
		Action.BACKSPACE:
			_erase()
		Action.DONE:
			if _name_label.text.length() >= PlayerProfile.MIN_NAME_LENGTH:
				_ask_for_confirmation()


func _on_action_menu_edge_reached(direction: Vector2i) -> void:
	Audio.play(&"squeak")
	var column: int = COLUMN_ABOVE_ACTION[_action_menu.index as Action]
	_action_menu.deactivate()
	_letter_menu.select(column if direction == Vector2i.DOWN else _lowest_letter(column))
	_letter_menu.activate()


func _lowest_letter(column: int) -> int:
	var index: int = _letters.size() - COLUMNS + column
	while not _letter_menu.is_enabled(index):
		index -= COLUMNS
	return index


func _on_answer_menu_chosen(answer: Answer) -> void:
	if answer == Answer.NO:
		_back_to_typing()
		return
	Controls.way_back = Callable()
	_answer_menu.freeze()
	_title.hide()
	_answers.hide()
	confirmed.emit(_name_label.text)
