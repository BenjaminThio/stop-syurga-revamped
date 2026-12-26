class_name MusicClock
extends RefCounted
## Tells how far the music has come, so that pictures and text can never drift away from it.
##
## Sound is not always available: a browser stays silent until the first key press, and a computer
## may have no audio device. The clock then counts the frames itself until the music moves.

## A smaller difference than this is not worth moving the music for.
const TOLERANCE: float = 0.5

## Seconds of music. Never runs backwards.
var time: float = 0.0

var _speed: float
var _last_heard: float = 0.0
var _was_moving: bool = false


## [param speed] is the pitch the music is played with.
func _init(speed: float = 1.0) -> void:
	_speed = speed


## Call this once in every frame.
func advance(delta: float) -> void:
	var heard: float = Audio.music_time()
	var is_moving: bool = heard > 0.0 and heard != _last_heard
	_last_heard = heard
	if not is_moving:
		time += delta * _speed
	elif not _was_moving and time - heard > TOLERANCE:
		# The music started late. Moving it forward is less strange than telling the story again.
		Audio.music.seek(time)
	else:
		time = maxf(time, heard)
	_was_moving = is_moving
