class_name SnackTable
extends Node2D
## The villain eating at his table.
##
## The whole meal is made of four animations that follow each other forever through the "next"
## setting of the [AnimationPlayer]: take_ring -> bite -> chew -> rest -> take_ring ...

const APPEAR_TIME: float = 0.3

@onready var _animations: AnimationPlayer = $AnimationPlayer
@onready var _chewing_sound: AudioStreamPlayer = $ChewingSound


func _ready() -> void:
	hide()


func start() -> void:
	modulate.a = 0.0
	show()
	create_tween().tween_property(self, ^"modulate:a", 1.0, APPEAR_TIME)
	_animations.play(&"take_ring")


func stop() -> void:
	# Keep the state: going back to the first key could switch the chewing sound on again.
	_animations.stop(true)
	_chewing_sound.stop()
	hide()
