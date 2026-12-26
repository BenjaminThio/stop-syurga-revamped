extends Control
## The main menu: continue, reset, settings, single attack, leaderboard and credits.

enum Option { CONTINUE, RESET, SETTINGS, SINGLE_ATTACK, LEADERBOARD, CREDITS }

const MUSIC: AudioStream = preload("res://Musics/mus_main_menu.ogg")
const MUSIC_VOLUME_DB: float = 5.0
const MUSIC_PITCH: float = 0.95
const FADE_TIME: float = 0.5

@onready var _player_name: Label = %PlayerName
@onready var _level: LocalizedLabel = %Level
@onready var _location_name: LocalizedLabel = %LocationName
@onready var _location_description: LocalizedLabel = %LocationDescription
## Everything that slides in again after the leaderboard.
@onready var _overview: Control = %Overview
@onready var _menu: ChoiceMenu = %Menu
@onready var _entrance: Entrance = %Entrance
@onready var _leaderboard: LeaderboardPanel = %Leaderboard
@onready var _rain_sound: AudioStreamPlayer = %RainSound


func _ready() -> void:
	var profile: PlayerProfile = Save.profile
	_player_name.text = profile.name
	_level.show_text(&"STAT_LEVEL", {"level": profile.level()})
	_location_name.text = "LOCATION_%d_NAME" % profile.location
	_location_description.text = "LOCATION_%d_DESCRIPTION" % profile.location
	Audio.play_music(MUSIC, MUSIC_VOLUME_DB, MUSIC_PITCH)


func _on_menu_chosen(option: int) -> void:
	if option == Option.LEADERBOARD:
		_open_leaderboard()
		return
	_fade_out_sounds()
	match option:
		Option.CONTINUE:
			Session.single_attack = Session.STORY_MODE
			Scenes.change(Scenes.BATTLE if Session.has_met_villain else Scenes.ENCOUNTER)
		Option.RESET:
			Session.is_resetting = true
			Scenes.change(Scenes.NEW_GAME)
		Option.SETTINGS:
			Session.return_scene = Scenes.MAIN_MENU
			Scenes.change(Scenes.SETTINGS, Scenes.Style.CURTAIN)
		Option.SINGLE_ATTACK:
			Scenes.change(Scenes.SINGLE_ATTACK, Scenes.Style.DIAMONDS)
		Option.CREDITS:
			Scenes.change(Scenes.CREDITS)


func _open_leaderboard() -> void:
	_menu.freeze()
	_overview.hide()
	_leaderboard.open()


func _on_leaderboard_closed() -> void:
	_overview.show()
	_entrance.play()
	_menu.activate()


func _fade_out_sounds() -> void:
	Audio.stop_music(FADE_TIME)
	create_tween().tween_property(_rain_sound, ^"volume_db", Audio.LOWEST_VOLUME_DB, FADE_TIME)
