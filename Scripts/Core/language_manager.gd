extends Node
## Autoload `Lang`. Everything about languages.
##
## Texts live in `res://Locale/*.csv` (one row per key, one column per language) and are imported
## by Godot into the TranslationServer. Adding a language means adding a column to the CSV files
## and its locale code to [constant LOCALES], and to [constant CJK_LOCALES] if the Undertale fonts
## cannot draw it. Its own button pictures are optional, see [constant ActionBar.PICTURES].

## Emitted after the locale, and therefore every translated text, has changed.
signal language_changed

## The order is the order shown in the settings menu, and the number stored in save files.
const LOCALES: PackedStringArray = ["en", "zh", "lzh", "ms", "ja"]
## Languages written with Chinese characters. The Undertale fonts have no glyphs for them.
const CJK_LOCALES: PackedStringArray = ["zh", "lzh", "ja"]
const CJK_FONT: FontFile = preload("res://Fonts/fusion-pixel-12px-monospaced-zh_hans.otf")

## Position of the active language in [constant LOCALES].
var index: int = 0:
	set(value):
		index = posmod(value, LOCALES.size())
		TranslationServer.set_locale(LOCALES[index])
		language_changed.emit()

var locale: String:
	get:
		return LOCALES[index]


## Translates [param key] and fills in the `{placeholders}` found in [param values].
func text(key: StringName, values: Dictionary = {}) -> String:
	var translated: String = tr(key)
	return translated if values.is_empty() else translated.format(values)


## Collects the numbered keys `PREFIX_1`, `PREFIX_2`, ... into one list of lines.
func lines(prefix: String, values: Dictionary = {}) -> PackedStringArray:
	var result: PackedStringArray = []
	var number: int = 1
	while true:
		var key: String = "%s_%d" % [prefix, number]
		var line: String = text(key, values)
		if line == key:
			break
		result.append(line)
		number += 1
	return result


## Picks one of the numbered keys at random.
func random_line(prefix: String, values: Dictionary = {}) -> String:
	return Array(lines(prefix, values)).pick_random()


func is_cjk() -> bool:
	return CJK_LOCALES.has(locale)


## Returns [param latin_font], or the pixel font that can draw the active language.
func font(latin_font: Font) -> Font:
	return CJK_FONT if is_cjk() else latin_font
