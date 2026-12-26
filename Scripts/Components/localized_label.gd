class_name LocalizedLabel
extends Label
## A label that swaps to a font which can draw the active language.
##
## Put a translation key in `text` and Godot translates it by itself. For texts with
## `{placeholders}`, call [method show_text] instead.

var _latin_font: Font
var _key: StringName = &""
var _values: Dictionary = {}


func _ready() -> void:
	_latin_font = get_theme_font(&"font")
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _latin_font != null:
		_refresh()


## Shows a translation with its placeholders filled in, and keeps it up to date.
func show_text(key: StringName, values: Dictionary = {}) -> void:
	_key = key
	_values = values
	if is_node_ready():
		_refresh()


func _refresh() -> void:
	add_theme_font_override(&"font", Lang.font(_latin_font))
	if not _key.is_empty():
		text = Lang.text(_key, _values)
