extends Control
## Practice mode: choose one of the attacks and fight only against that one.
##
## The screen has three stops from left to right: the exit sign, the list and the endless box. There
## is a secret: leave the list from attacks with these soul colours, in this order.

enum Stop { EXIT, LIST, ENDLESS }

const MUSIC: AudioStream = preload("res://Musics/single_attack.ogg")
const MUSIC_VOLUME_DB: float = -5.0
const FADE_TIME: float = 0.5
const SECRET: Array[Soul.Form] = [
	Soul.Form.DETERMINATION,
	Soul.Form.INTEGRITY,
	Soul.Form.KINDNESS,
	Soul.Form.PERSEVERANCE,
	Soul.Form.JUSTICE,
]

var _stop: Stop = Stop.LIST
## The souls of the last attacks from which the list was left.
var _trail: Array[Soul.Form] = []

@onready var _menu: ChoiceMenu = %Menu
@onready var _exit_sign: LedSign = %ExitSign
@onready var _endless_title: Label = %EndlessTitle
@onready var _endless_box: CheckBox = %EndlessBox
@onready var _endless_panel: Panel = %EndlessPanel
@onready var _soul: Sprite2D = %Soul


func _ready() -> void:
	Audio.play_music(MUSIC, MUSIC_VOLUME_DB)
	_build_list()
	_endless_box.set_pressed_no_signal(Save.settings.endless)
	_paint_endless_panel()


## Only reached while the list is inactive, because an active list uses these actions itself.
func _unhandled_input(event: InputEvent) -> void:
	if DirectionPad.is_minor(event):
		return
	if event.is_action_pressed(&"left"):
		_go_to_next_stop(-1)
	elif event.is_action_pressed(&"right"):
		_go_to_next_stop(1)
	elif event.is_action_pressed(&"accept"):
		_use_stop()
	elif event.is_action_pressed(&"cancel"):
		_leave()


func _build_list() -> void:
	var titles: PackedStringArray = []
	var colors: Array[Color] = []
	for index: int in AttackCatalog.count():
		titles.append(AttackCatalog.title(index))
		colors.append(AttackCatalog.soul_color(index))
	_menu.option_colors = colors
	_menu.build(titles)
	# Coming back from a practice fight: continue where the player was.
	if not Session.is_story_mode():
		_menu.select(Session.single_attack)


func _go_to_next_stop(step: int) -> void:
	Audio.play(&"squeak")
	if _stop == Stop.LIST:
		_remember(AttackCatalog.at(_menu.index).soul_form)
	_stop = posmod(_stop + step, Stop.size()) as Stop
	_show_stop()


func _show_stop() -> void:
	if _stop == Stop.LIST:
		_menu.activate()
	else:
		_menu.deactivate()
	if _stop != Stop.EXIT:
		_exit_sign.switch_off()
	elif _is_secret_found():
		_exit_sign.run()
	else:
		_exit_sign.show_color(AttackCatalog.soul_color(_menu.index))
	_endless_title.modulate = Color.YELLOW if _stop == Stop.ENDLESS else Color.WHITE


func _use_stop() -> void:
	if _stop == Stop.ENDLESS:
		Audio.play(&"select")
		_endless_box.button_pressed = not _endless_box.button_pressed
	elif _is_secret_found():
		Audio.play(&"select")
		_fade_out_and_change(Scenes.EASTER_EGG)
	else:
		_leave()


func _leave() -> void:
	Audio.play(&"select")
	_fade_out_and_change(Scenes.MAIN_MENU)


func _fade_out_and_change(scene: String) -> void:
	Session.single_attack = Session.STORY_MODE
	Audio.stop_music(FADE_TIME)
	Scenes.change(scene, Scenes.Style.DIAMONDS)


func _remember(form: Soul.Form) -> void:
	_trail.append(form)
	if _trail.size() > SECRET.size():
		_trail.pop_front()


func _is_secret_found() -> bool:
	return _trail == SECRET


func _paint_endless_panel() -> void:
	_endless_panel.self_modulate = Color.GREEN if Save.settings.endless else Color.RED


func _on_menu_chosen(index: int) -> void:
	_menu.freeze()
	Session.single_attack = index
	Audio.stop_music(FADE_TIME)
	Scenes.set_focus(_soul.global_position)
	Scenes.change(Scenes.BATTLE, Scenes.Style.HEART)


func _on_menu_edge_reached(direction: Vector2i) -> void:
	_go_to_next_stop(direction.x)


func _on_endless_box_toggled(is_on: bool) -> void:
	Save.settings.endless = is_on
	Save.write()
	_paint_endless_panel()
