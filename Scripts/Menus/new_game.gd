extends Control
## A new game: first the instructions, then the name of the player.

const MUSIC: AudioStream = preload("res://Musics/mus_start_menu.ogg")
const FADE_TIME: float = 0.5

@onready var _instruction: InstructionScreen = %Instruction
@onready var _name_entry: NameEntry = %NameEntry


func _ready() -> void:
	Audio.play_music(MUSIC)
	# Someone who resets the game knows the controls already.
	if Session.is_resetting:
		_show_name_entry()
	else:
		_show_instruction()


func _show_instruction() -> void:
	_name_entry.close()
	_instruction.open()


func _show_name_entry() -> void:
	_instruction.close()
	_name_entry.open()


func _on_settings_chosen() -> void:
	Session.return_scene = Scenes.NEW_GAME
	Audio.stop_music(FADE_TIME)
	Scenes.change(Scenes.SETTINGS, Scenes.Style.CURTAIN)


func _on_name_cancelled() -> void:
	if not Session.is_resetting:
		_show_instruction()
		return
	Session.is_resetting = false
	Audio.stop_music(FADE_TIME)
	Scenes.change(Scenes.MAIN_MENU)


## Nothing is erased before this moment.
func _on_name_confirmed(player_name: String) -> void:
	Save.start_new_game(player_name)
	Session.is_resetting = false
	Session.has_met_villain = false
	Session.single_attack = Session.STORY_MODE
	Audio.stop_music()
	var cymbal_time: float = Audio.play(&"cymbal")
	Scenes.change(Scenes.ENCOUNTER, Scenes.Style.FADE, cymbal_time, Color.WHITE, FADE_TIME)
