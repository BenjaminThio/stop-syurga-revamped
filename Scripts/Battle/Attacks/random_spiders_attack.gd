class_name RandomSpidersAttack
extends WebAttack

const COUNT: int = 50
const GAP: float = 0.4


func _perform() -> void:
	for i: int in COUNT:
		spawn_spider(random_direction(), randf_range(200.0, 250.0), random_web())
		await wait(GAP)
	await wait(LAST_WAIT)
