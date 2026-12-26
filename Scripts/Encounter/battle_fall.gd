class_name BattleFall
extends Node2D
## The moment a battle begins: the world goes black, the soul blinks and glides onto the FIGHT button.
##
## Its children stand where the fall starts. Where it ends is written in [BattleLayout].

const BLINKS: int = 2

@onready var _villain: Sprite2D = $Villain
@onready var _soul: Sprite2D = $Soul
@onready var _blackout: ColorRect = $Blackout


func _ready() -> void:
	hide()


## Finishes when both have landed.
func play() -> void:
	show()
	for blink: int in BLINKS:
		await _blink()
	await _fall()


func _blink() -> void:
	var duration: float = Audio.play(&"blink")
	var tween: Tween = create_tween()
	tween.tween_callback(_blackout.show)
	tween.tween_interval(duration)
	tween.tween_callback(_blackout.hide)
	tween.tween_interval(duration)
	await tween.finished


func _fall() -> void:
	var duration: float = Audio.play(&"battlefall")
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_soul, ^"position", BattleLayout.SOUL_POSITION, duration)
	tween.tween_property(_soul, ^"scale", BattleLayout.SOUL_SCALE, duration)
	tween.tween_property(_villain, ^"position", BattleLayout.VILLAIN_POSITION, duration)
	tween.tween_property(_villain, ^"scale", BattleLayout.VILLAIN_SCALE, duration)
	tween.tween_property(_villain, ^"rotation", 0.0, duration)
	await tween.finished
