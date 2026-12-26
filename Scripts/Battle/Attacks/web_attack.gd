@abstract
class_name WebAttack
extends BattleAttack
## Shared by all attacks on the purple soul: things that travel along the webs.

const SPIDER: PackedScene = preload("res://Instances/Projectiles/spider.tscn")
const SPIDER_DISTANCE: float = 200.0
const LAST_WAIT: float = 5.0


## [param direction] 1 crawls to the right, -1 to the left.
func spawn_spider(direction: float, speed: float, web: int) -> void:
	var spider: Projectile = SPIDER.instantiate()
	spider.position = web_start(direction, web, SPIDER_DISTANCE)
	spider.velocity = Vector2(direction * speed, 0.0)
	add_child(spider)


## A place next to the box on the side something moving in [param direction] comes from.
func web_start(direction: float, web: int, distance: float) -> Vector2:
	return Vector2(box.center().x - direction * (box.size.x / 2.0 - BattleBox.BORDER + distance), box.web_y(web))


func random_direction() -> float:
	return -1.0 if randf() < 0.5 else 1.0


func random_web() -> int:
	return randi() % BattleBox.WEB_COUNT
