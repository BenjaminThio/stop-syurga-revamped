class_name VolumeSlider
extends HSlider
## Volume of one audio bus in percent. Works with the mouse, and with [method step_by] for the keyboard.

const KEYBOARD_STEP: float = 10.0

@export var bus: StringName = &"Master"
## The variable in [GameSettings] that remembers this volume.
@export var setting: StringName = &"master_volume"
@export var gradient: Gradient

@onready var _scale_picture: TextureRect = %Scale
@onready var _percentage: Label = %Percentage


func _ready() -> void:
	var fraction: float = Save.settings.get(setting)
	set_value_no_signal(fraction * max_value)
	_refresh()
	value_changed.connect(_on_value_changed)
	drag_ended.connect(_on_drag_ended)


## [param direction] is -1 or 1.
func step_by(direction: int) -> void:
	value += KEYBOARD_STEP * direction
	Save.write()


func _on_value_changed(new_value: float) -> void:
	var fraction: float = new_value / max_value
	Save.settings.set(setting, fraction)
	Audio.set_bus_volume(bus, fraction)
	_refresh()


func _on_drag_ended(has_changed: bool) -> void:
	if has_changed:
		Save.write()
		Audio.play(&"squeak")


func _refresh() -> void:
	_scale_picture.self_modulate = gradient.sample(value / max_value)
	_percentage.text = "%d%%" % roundi(value)
