class_name FireHand
extends Sprite2D
## Sweeps along one side of the box and drops a row of fireballs.

const FIREBALL: PackedScene = preload("res://Instances/Projectiles/fireball.tscn")
const SWEEP_TIME: float = 1.0
const FIREBALL_GAP: float = 0.17
const RELEASE_DELAY: float = 0.1

var sweep: Vector2 = Vector2.ZERO
var target: Node2D

var _fireballs: Array[Fireball] = []


func _ready() -> void:
	rotation = sweep.angle()
	var movement: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	movement.tween_property(self, ^"position", position + sweep, SWEEP_TIME)
	movement.tween_callback(hide)
	movement.tween_interval(RELEASE_DELAY)
	movement.tween_callback(_release)
	var dropping: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	dropping.set_loops(ceili(SWEEP_TIME / FIREBALL_GAP))
	dropping.tween_callback(_drop_fireball)
	dropping.tween_interval(FIREBALL_GAP)


func _drop_fireball() -> void:
	var fireball: Fireball = FIREBALL.instantiate()
	fireball.position = position
	add_sibling(fireball)
	_fireballs.append(fireball)


func _release() -> void:
	for fireball: Fireball in _fireballs:
		fireball.fly_to(target.global_position)
	queue_free()
