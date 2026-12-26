class_name JusticeForm
extends SoulForm
## Yellow: walks in all directions, upside down, and shoots.

const BULLET: PackedScene = preload("res://Instances/Projectiles/bullet.tscn")
const MUZZLE: Vector2 = Vector2(0.0, -9.0)


func enter() -> void:
	soul.turn(PI)


func move(_delta: float) -> void:
	_walk_freely()


func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"accept"):
		var bullet: Bullet = BULLET.instantiate()
		bullet.position = soul.position + MUZZLE
		soul.add_sibling(bullet)
		soul.get_parent().move_child(bullet, soul.get_index())
		Audio.play(&"shoot")
