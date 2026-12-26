extends Control
## First scene of the game. Gets everything slow out of the way before the intro starts.

## Loaded while a visitor of the web page looks for the mouse. The most likely ones come first.
const LOAD_AHEAD: PackedStringArray = [
	Scenes.LOGO, Scenes.MAIN_MENU, Scenes.BATTLE, Scenes.ENCOUNTER, Scenes.NEW_GAME, Scenes.SINGLE_ATTACK,
	Scenes.SETTINGS, Scenes.CREDITS,
]

@onready var _warm_up: ShaderWarmUp = $ShaderWarmUp
@onready var _prompt: LocalizedLabel = $Cover/Prompt
@onready var _heart: LoadingHeart = $Cover/LoadingHeart


func _ready() -> void:
	_prompt.hide()
	Touch.is_suspended = true
	set_process_input(false)
	# The heart has to be on the screen before everything stands still.
	for i: int in 2:
		await get_tree().process_frame
	Scenes.prepare(Scenes.INTRO)
	Audio.prepare_samples()
	await _warm_up.run()
	_heart.hide()
	if OS.has_feature("web"):
		# Browsers keep a page silent until the player clicks or presses a key. Starting without
		# that would play the intro without its music.
		if Touch.is_active:
			_prompt.show_text(&"UI_TAP_TO_START")
		_prompt.show()
		create_tween().set_loops().tween_property(_prompt, ^"self_modulate:a", 1.0, 1.2).from(0.2)
		set_process_input(true)
		_load_ahead()
	else:
		_start()


func _exit_tree() -> void:
	Touch.is_suspended = false


func _input(event: InputEvent) -> void:
	# Browsers allow fullscreen when a finger is lifted, not yet when it comes down.
	var is_tap: bool = event is InputEventScreenTouch and not event.is_pressed()
	var is_press: bool = (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() \
			and event.device != InputEvent.DEVICE_ID_EMULATION
	if not is_tap and not is_press:
		return
	get_viewport().set_input_as_handled()
	if is_tap and Touch.is_phone():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_start()


## Without threads each of these loads stops the picture for a moment. On this screen it does not
## matter, and later the game does not have to stop for them.
func _load_ahead() -> void:
	for path: String in LOAD_AHEAD:
		for i: int in 3:
			await get_tree().process_frame
		if Scenes.is_changing:
			return
		Scenes.prepare(path)


func _start() -> void:
	set_process_input(false)
	Scenes.change(Scenes.INTRO, Scenes.Style.FADE, 0.2)
