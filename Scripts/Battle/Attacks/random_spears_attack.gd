class_name RandomSpearsAttack
extends SpearAttack
## Some red spears, then some yellow ones, from random sides.

const RED_SPEED: float = 112.0
const RED_GAP: float = 0.25
const YELLOW_SPEED: float = 134.0
const YELLOW_GAP: float = 0.4
const PAUSE_BETWEEN: float = 0.5
const LAST_WAIT: float = 5.0

var _red_count: int
var _yellow_count: int


func _init(red_count: int, yellow_count: int) -> void:
	_red_count = red_count
	_yellow_count = yellow_count


func _perform() -> void:
	for i: int in _red_count:
		throw(Type.RED, DIRECTIONS.pick_random() as Vector2, RED_SPEED)
		await wait(RED_GAP)
	if _red_count > 0 and _yellow_count > 0:
		await wait(PAUSE_BETWEEN)
	for i: int in _yellow_count:
		throw(Type.YELLOW, DIRECTIONS.pick_random() as Vector2, YELLOW_SPEED)
		await wait(YELLOW_GAP)
	await wait(LAST_WAIT)
