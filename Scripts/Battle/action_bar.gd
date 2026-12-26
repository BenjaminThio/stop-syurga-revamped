class_name ActionBar
extends Node2D
## The four buttons. The soul stands on the selected one.

signal chosen(action: Action)

enum Action { FIGHT, ACT, ITEM, MERCY }

## Languages with their own button pictures. All others show the English ones.
const PICTURES: Dictionary[String, StringName] = {
	"zh": &"chinese",
	"lzh": &"chinese",
	"ms": &"malay",
	"ja": &"japanese",
}

var selected: Action = Action.FIGHT
var soul: Soul

var _buttons: Array[AnimatedSprite2D] = []
var _hidden_actions: Array[Action] = []


func _ready() -> void:
	_buttons.assign(get_children())
	for button: AnimatedSprite2D in _buttons:
		button.animation = PICTURES.get(Lang.locale, &"default")
	deactivate()


func activate() -> void:
	light_up()
	soul.point_at(button_position(selected))
	set_process_unhandled_input(true)


## The soul covers the icon of the selected button, so the button has to be the one without it.
func light_up() -> void:
	_buttons[selected].frame = 1


## Ignores the keyboard but keeps the selected button lit.
func freeze() -> void:
	set_process_unhandled_input(false)


func deactivate() -> void:
	freeze()
	_buttons[selected].frame = 0


func remove(action: Action) -> void:
	_hidden_actions.append(action)
	_buttons[action].hide()


func button_position(action: Action) -> Vector2:
	return position + _buttons[action].position


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_move(-1)
	elif event.is_action_pressed(&"right"):
		_move(1)
	elif event.is_action_pressed(&"accept"):
		Audio.play(&"select")
		chosen.emit(selected)
	else:
		return
	get_viewport().set_input_as_handled()


func _move(step: int) -> void:
	_buttons[selected].frame = 0
	selected = posmod(selected + step, _buttons.size()) as Action
	while _hidden_actions.has(selected):
		selected = posmod(selected + step, _buttons.size()) as Action
	Audio.play(&"squeak")
	activate()
