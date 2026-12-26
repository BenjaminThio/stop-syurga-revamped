class_name KeyButton
extends Button
## One keyboard key in the list of controls. It stays pressed while it waits for a new key.

const LATIN_FONT: FontFile = preload("res://Fonts/DTM-Sans.otf")
const SELECTED_COLOR: Color = Color.YELLOW
const SHAKES: int = 10
const SHAKE_INTERVAL: float = 0.03
const SHAKE_STRENGTH: float = 3.0

## The binding this button stands for.
var event: InputEventKey

var _shake_tween: Tween


func _ready() -> void:
	offset_transform_enabled = true
	text = Controls.key_name(event)
	_update_font()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_update_font()


func set_selected(is_selected: bool) -> void:
	if is_selected == has_theme_color_override(&"font_color"):
		return
	for color_name: StringName in [&"font_color", &"font_hover_color"] as Array[StringName]:
		if is_selected:
			add_theme_color_override(color_name, SELECTED_COLOR)
		else:
			remove_theme_color_override(color_name)


## Shakes its head: the new key cannot be used.
func refuse() -> void:
	if _shake_tween != null:
		_shake_tween.kill()
	_shake_tween = create_tween().set_loops(SHAKES)
	_shake_tween.tween_property(self, ^"offset_transform_position:x", SHAKE_STRENGTH, SHAKE_INTERVAL / 2.0)
	_shake_tween.tween_property(self, ^"offset_transform_position:x", -SHAKE_STRENGTH, SHAKE_INTERVAL)
	_shake_tween.tween_property(self, ^"offset_transform_position:x", 0.0, SHAKE_INTERVAL / 2.0)


func _update_font() -> void:
	add_theme_font_override(&"font", Lang.font(LATIN_FONT))
