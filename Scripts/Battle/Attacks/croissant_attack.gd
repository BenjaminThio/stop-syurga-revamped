class_name CroissantAttack
extends WebAttack

const CROISSANT: PackedScene = preload("res://Instances/Projectiles/croissant.tscn")
const COUNT: int = 20
const GAP: float = 1.0
const DISTANCE: float = 300.0


func _perform() -> void:
	for i: int in COUNT:
		var croissant: Croissant = CROISSANT.instantiate()
		croissant.direction = random_direction()
		croissant.position = web_start(croissant.direction, random_web(), DISTANCE)
		add_child(croissant)
		await wait(GAP)
	await wait(LAST_WAIT)
