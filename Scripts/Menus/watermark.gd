class_name Watermark
extends Label
## The line at the bottom of the menus: game name, version and author.
##
## `text` holds the pattern. The name and the version come from the project settings, so a release
## only has to change them in one place.


func _ready() -> void:
	text = text.format({
		"name": ProjectSettings.get_setting("application/config/name"),
		"version": ProjectSettings.get_setting("application/config/version"),
	})
