class_name InstructionScreen
extends Control
## The controls, shown before a new game starts.

signal begin_chosen
signal settings_chosen

enum Option { BEGIN_GAME, SETTINGS }

@onready var _title: LocalizedLabel = %Title
@onready var _confirm: LocalizedLabel = %Confirm
@onready var _cancel: LocalizedLabel = %Cancel
@onready var _fullscreen: LocalizedLabel = %Fullscreen
@onready var _quit: LocalizedLabel = %Quit
@onready var _menu: ChoiceMenu = %Menu


func _ready() -> void:
	Touch.active_changed.connect(_show_keys)
	_show_keys()
	_title.text = "--- %s ---" % Lang.text(&"INSTRUCTION_TITLE")


func _show_keys() -> void:
	_confirm.show_text(&"INSTRUCTION_CONFIRM", {"keys": Controls.describe(&"accept")})
	_cancel.show_text(&"INSTRUCTION_CANCEL", {"keys": Controls.describe(&"cancel")})
	_fullscreen.show_text(&"INSTRUCTION_FULLSCREEN", {"keys": Controls.describe(&"fullscreen")})
	_quit.show_text(&"INSTRUCTION_QUIT", {"keys": Controls.describe(&"quit")})
	_fullscreen.visible = not Touch.is_active
	# A web page cannot close itself, and a phone has its own way to leave an app.
	_quit.visible = not Touch.is_active and not OS.has_feature("web")


func open() -> void:
	show()
	_menu.activate()


func close() -> void:
	hide()
	_menu.deactivate()


func _on_menu_chosen(option: Option) -> void:
	if option == Option.BEGIN_GAME:
		begin_chosen.emit()
	else:
		settings_chosen.emit()
