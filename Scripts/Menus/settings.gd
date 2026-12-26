extends Control
## Language, volumes and controls. Every change applies at once and is saved.

enum Option { EXIT, LANGUAGE, MASTER, MUSIC, SOUND }

## The music starts when the curtain is open.
const MUSIC_DELAY: float = 1.5
const FADE_TIME: float = 0.5

var _music_tween: Tween

@onready var _background: SeasonalBackground = %Background
@onready var _language_name: Label = %LanguageName
@onready var _menu: ChoiceMenu = %Menu
@onready var _sliders: Dictionary[Option, VolumeSlider] = {
	Option.MASTER: %MasterSlider,
	Option.MUSIC: %MusicSlider,
	Option.SOUND: %SoundSlider,
}
@onready var _key_list: KeyList = %KeyList


func _ready() -> void:
	Audio.stop_music()
	Audio.play(&"harpnoise")
	Touch.active_changed.connect(_show_or_hide_key_list)
	_show_or_hide_key_list()
	_music_tween = create_tween()
	_music_tween.tween_callback(Audio.play_music.bind(_background.music())).set_delay(MUSIC_DELAY)


func _change_language(step: int) -> void:
	Lang.index += step
	Audio.play(&"squeak")
	Save.write()


func _leave() -> void:
	_menu.freeze()
	# The mouse wheel changes a volume without a clear end, so it is saved here at the latest.
	Save.write()
	_music_tween.kill()
	Audio.stop_music(FADE_TIME)
	Scenes.change(Session.return_scene, Scenes.Style.CURTAIN)


## There are no keys to choose on a phone.
func _show_or_hide_key_list() -> void:
	_key_list.visible = not Touch.is_active
	if Touch.is_active and not _menu.is_active and not Scenes.is_changing:
		_on_key_list_edge_reached(Vector2i.LEFT)


func _enter_key_list(is_from_below: bool) -> void:
	Audio.play(&"squeak")
	if not _key_list.visible:
		_menu.select(Option.SOUND if is_from_below else Option.EXIT)
		return
	_menu.deactivate()
	_paint_language_name()
	_key_list.enter(is_from_below)


func _on_menu_chosen(option: Option) -> void:
	if option == Option.EXIT:
		_leave()
	elif option == Option.LANGUAGE:
		_change_language(1)


## Left and right change the value of the selected option, up and down continue in the list of keys.
func _on_menu_edge_reached(direction: Vector2i) -> void:
	var option: Option = _menu.index as Option
	if direction.y != 0:
		_enter_key_list(direction == Vector2i.UP)
	elif option == Option.LANGUAGE:
		_change_language(direction.x)
	elif _sliders.has(option):
		_sliders[option].step_by(direction.x)
		Audio.play(&"squeak")
	elif direction == Vector2i.RIGHT:
		_enter_key_list(false)


func _on_menu_selection_changed(_index: int) -> void:
	_paint_language_name()


func _on_key_list_edge_reached(direction: Vector2i) -> void:
	Audio.play(&"squeak")
	_key_list.leave()
	_menu.select(Option.SOUND if direction == Vector2i.UP else Option.EXIT)
	_menu.activate()
	_paint_language_name()


func _paint_language_name() -> void:
	var is_selected: bool = _menu.is_active and _menu.index == Option.LANGUAGE
	_language_name.add_theme_color_override(&"font_color", _menu.highlight_color if is_selected else _menu.normal_color)
