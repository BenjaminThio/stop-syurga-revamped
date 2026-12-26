class_name KeyRow
extends HBoxContainer
## One action in the list of controls: its name, followed by all of its keys.

signal key_pressed(button: KeyButton)

const KEY_BUTTON_SCENE: PackedScene = preload("res://Instances/Menus/key_button.tscn")

## Set this before adding the row to the scene.
var action: StringName
var buttons: Array[KeyButton] = []

@onready var title: LocalizedLabel = %Title
@onready var _keys: HBoxContainer = %Keys


func _ready() -> void:
	title.text = "ACTION_%s" % action.to_upper()
	refresh()


## Shows the current bindings of the action.
func refresh() -> void:
	for button: KeyButton in buttons:
		button.queue_free()
	buttons.clear()
	for event: InputEventKey in Controls.keys(action):
		var button: KeyButton = KEY_BUTTON_SCENE.instantiate()
		button.event = event
		button.pressed.connect(key_pressed.emit.bind(button))
		_keys.add_child(button)
		buttons.append(button)
