class_name Intro
extends Control
## Tells the story of the game in nine lines with pictures, in time with the music.

const MUSIC: AudioStream = preload("res://Musics/mus_intro.ogg")
const MUSIC_PITCH: float = 1.02
const LEAVE_TIME: float = 1.0
## Letters can appear faster than the typing sound is pleasant to hear.
const MINIMUM_BLIP_GAP: float = 0.055

## One for each line, in the same order.
@export var pictures: Array[CanvasItem] = []

var _timeline: IntroTimeline
var _clock: MusicClock = MusicClock.new(MUSIC_PITCH)
var _line: int = -1
var _blip_gap_left: float = 0.0

@onready var _text: LocalizedLabel = %Text


func _ready() -> void:
	_timeline = IntroTimeline.new(Lang.lines("INTRO"), MUSIC.get_length())
	Audio.play_music(MUSIC, 0.0, MUSIC_PITCH)
	Scenes.prepare(Scenes.LOGO)
	_show_moment(0.0)


func _process(delta: float) -> void:
	_blip_gap_left -= delta
	_clock.advance(delta)
	_show_moment(_clock.time)
	if _clock.time >= _timeline.end:
		_leave()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"accept"):
		get_viewport().set_input_as_handled()
		_leave()


func _show_moment(time: float) -> void:
	_show_text(time)
	for line: int in pictures.size():
		_show_picture(line, time)


func _show_text(time: float) -> void:
	var line: int = _timeline.line_at(time)
	if line != _line:
		_line = line
		_text.text = _timeline.lines[line]
		_text.visible_characters = 0
	var characters: int = _timeline.visible_characters(line, time)
	if characters > _text.visible_characters:
		_blip(_text.text[characters - 1])
	_text.visible_characters = characters


func _show_picture(line: int, time: float) -> void:
	var picture: CanvasItem = pictures[line]
	picture.modulate.a = _timeline.picture_opacity(line, time)
	picture.visible = picture.modulate.a > 0.0
	if picture.visible and picture is AnimatedPicture:
		(picture as AnimatedPicture).show_moment(_timeline.seconds_since_start(line, time))


func _blip(character: String) -> void:
	if _blip_gap_left <= 0.0 and not Typewriter.SILENT_CHARACTERS.contains(character):
		_blip_gap_left = MINIMUM_BLIP_GAP
		Audio.play(&"txt_typing")


func _leave() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	Audio.stop_music(LEAVE_TIME)
	Scenes.change(Scenes.LOGO, Scenes.Style.FADE, LEAVE_TIME)
