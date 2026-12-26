class_name AnimatedPicture
extends Node2D
## A picture of the intro that moves. Its [AnimationPlayer] needs an animation called "show".

@onready var _animations: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	_animations.assigned_animation = &"show"


## Poses the picture as it looks [param seconds] after it appeared.
func show_moment(seconds: float) -> void:
	_animations.seek(clampf(seconds, 0.0, _animations.current_animation_length), true)
