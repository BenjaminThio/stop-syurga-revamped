class_name Shield
extends Node2D
## The shield of the green soul.

const TURN_TIME: float = 0.05
const FLASH_TIME: float = 0.15

## Where the shield is pointing.
var facing: Vector2 = Vector2.UP

var _turn_tween: Tween
var _flash_tween: Tween

@onready var _plate: Node2D = $Plate
@onready var _sprite: AnimatedSprite2D = $Plate/Sprite
@onready var _area: Area2D = $Area


func _ready() -> void:
	hide()


func raise() -> void:
	facing = Vector2.UP
	_area.rotation = 0.0
	_plate.rotation = 0.0
	show()


func lower() -> void:
	hide()


## The area turns at once and the picture follows within three frames, so a shield that was raised
## in time always counts.
func face(direction: Vector2) -> void:
	facing = direction
	_area.rotation = direction.angle() + PI / 2.0
	if _turn_tween != null:
		_turn_tween.kill()
	_turn_tween = create_tween()
	_turn_tween.tween_property(_plate, ^"rotation",
			_plate.rotation + angle_difference(_plate.rotation, _area.rotation), TURN_TIME)


func block_spears() -> void:
	for area: Area2D in _area.get_overlapping_areas():
		var spear: Spear = area as Spear
		if spear != null and spear.side == facing and not spear.is_queued_for_deletion():
			spear.queue_free()
			_flash(spear)


func _flash(spear: Spear) -> void:
	Audio.play(&"bell")
	Burst.spawn(spear, Color(0.5, 0.9, 1.0), 6)
	_sprite.frame = 1
	if _flash_tween != null:
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(_sprite, ^"frame", 0, 0.0).set_delay(FLASH_TIME)
