class_name SpiderGapAttack
extends WebAttack
## A constant stream of spiders on all three webs with a gap that moves.

const ROUNDS: int = 30
const ROUND_TIME: float = 0.7
const LAST_SPIDERS: int = 8


func _perform() -> void:
	for i: int in ROUNDS:
		spawn_spider(-1.0, 370.0, 1)
		spawn_spider(-1.0, 180.0, 0)
		await wait(ROUND_TIME)
		spawn_spider(1.0, 200.0, 2)
	for i: int in LAST_SPIDERS:
		spawn_spider(-1.0, 400.0, 1)
		await wait(0.1)
	await wait(LAST_WAIT)
