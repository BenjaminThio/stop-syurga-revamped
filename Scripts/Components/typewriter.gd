class_name Typewriter
extends LocalizedLabel
## Reveals a text letter by letter, with a voice.
##
## The whole text is laid out once and letters are then uncovered with `visible_characters`, so a
## new letter costs one redraw. Words also never jump to the next line while they are being typed.

## The current text is completely visible.
signal finished
signal _confirmed

## A pause after these makes a sentence breathe. A run like "..." or "?!" counts once.
const SENTENCE_ENDS: String = ".!?。！？…"
const SILENT_CHARACTERS: String = " \n\t.,!?:;'\"-()[]*…。、，！？：；「」“”"

@export var seconds_per_character: float = 0.03
## Extra seconds after the end of a sentence.
@export var sentence_pause: float = 0.0
## A sound name from [member Audio.SOUNDS]. Leave empty for silence.
@export var voice: StringName = &""
## Letters can appear faster than sounds are pleasant to hear.
@export var minimum_voice_gap: float = 0.055

var is_typing: bool = false

var _time_left: float = 0.0
var _voice_time_left: float = 0.0
var _is_waiting_for_confirmation: bool = false


func _init() -> void:
	visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	set_process(false)


func _ready() -> void:
	super()
	set_process_unhandled_input(false)


## Starts typing. Await [signal finished] to continue afterwards.
func type(content: String) -> void:
	text = content
	visible_characters = 0
	is_typing = true
	_time_left = 0.0
	_voice_time_left = 0.0
	set_process(true)


## Types each page and waits until the player has confirmed it.
func say(pages: PackedStringArray) -> void:
	set_process_unhandled_input(true)
	for page: String in pages:
		type(page)
		await finished
		_is_waiting_for_confirmation = true
		await _confirmed
	set_process_unhandled_input(false)


## Shows the rest of the text at once.
func finish() -> void:
	if not is_typing:
		return
	is_typing = false
	visible_characters = -1
	set_process(false)
	finished.emit()


func clear() -> void:
	is_typing = false
	text = ""
	visible_characters = -1
	set_process(false)


func _process(delta: float) -> void:
	_time_left -= delta
	_voice_time_left -= delta
	while _time_left <= 0.0 and is_typing:
		_show_next_character()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"accept") and _is_waiting_for_confirmation:
		_is_waiting_for_confirmation = false
		get_viewport().set_input_as_handled()
		_confirmed.emit()
	elif event.is_action_pressed(&"cancel") and is_typing:
		get_viewport().set_input_as_handled()
		finish()


func _show_next_character() -> void:
	if visible_characters >= text.length():
		finish()
		return
	var character: String = text[visible_characters]
	visible_characters += 1
	_time_left += _duration_of(character)
	if not voice.is_empty() and _voice_time_left <= 0.0 and not SILENT_CHARACTERS.contains(character):
		_voice_time_left = minimum_voice_gap
		Audio.play(voice)


func _duration_of(character: String) -> float:
	if character == "\n":
		return 0.0
	var next: String = text[visible_characters] if visible_characters < text.length() else ""
	var ends_sentence: bool = SENTENCE_ENDS.contains(character) and not next.is_empty() and not SENTENCE_ENDS.contains(next)
	return seconds_per_character + (sentence_pause if ends_sentence else 0.0)
