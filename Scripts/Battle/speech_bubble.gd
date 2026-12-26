class_name SpeechBubble
extends PanelContainer
## What the villain says. The panel grows with the text because it is a container.

const NORMAL_GAP: float = 0.03
const SLOW_GAP: float = 0.1
const POP_TIME: float = 0.15

@onready var _text: Typewriter = $Text


func _ready() -> void:
	hide()


## Await it: returns when the player has confirmed the last line.
func say(lines: PackedStringArray, is_slow: bool = false) -> void:
	_text.seconds_per_character = SLOW_GAP if is_slow else NORMAL_GAP
	_text.clear()
	reset_size()
	show()
	pivot_offset_ratio = Vector2(0.0, 0.4)
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"scale", Vector2.ONE, POP_TIME).from(Vector2(0.6, 0.6)) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _text.say(lines)
	hide()
