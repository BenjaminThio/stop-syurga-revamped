class_name LocalizedButton
extends Button
## A button for mouse and finger with a font that can draw the active language. Put a translation key
## in `text`. The keyboard is up to the screen it belongs to.

@export var sound: StringName = &"select"

var _latin_font: Font


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	_latin_font = get_theme_font(&"font")
	_choose_font()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _latin_font != null:
		_choose_font()


func _pressed() -> void:
	if not sound.is_empty():
		Audio.play(sound)


func _choose_font() -> void:
	add_theme_font_override(&"font", Lang.font(_latin_font))
