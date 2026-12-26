class_name SocialLink
extends TextureButton
## A picture that grows while the mouse is over it, and opens a web page.

const HOVER_SCALE: Vector2 = Vector2(1.25, 1.25)
const HOVER_TIME: float = 0.2

@export var url: String = ""

var _tween: Tween


func _ready() -> void:
	# The offset transform is only visual. With the real `scale` the clickable area would grow too, and
	# the button could enter and leave the mouse again and again at its edge.
	offset_transform_enabled = true
	mouse_entered.connect(_scale_to.bind(HOVER_SCALE))
	mouse_exited.connect(_scale_to.bind(Vector2.ONE))


func _pressed() -> void:
	OS.shell_open(url)


func _scale_to(target: Vector2) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"offset_transform_scale", target, HOVER_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
