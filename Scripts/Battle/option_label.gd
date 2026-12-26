class_name OptionLabel
extends LocalizedLabel
## An option in the box. A name that is too long is written smaller, because a wider label would push
## the next column out of the box.

const SMALLEST_FONT_SIZE: int = 12


func _ready() -> void:
	super()
	var font: Font = get_theme_font(&"font")
	var font_size: int = get_theme_font_size(&"font_size")
	var width: float = font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > custom_minimum_size.x:
		add_theme_font_size_override(&"font_size", maxi(floori(font_size * custom_minimum_size.x / width), SMALLEST_FONT_SIZE))
