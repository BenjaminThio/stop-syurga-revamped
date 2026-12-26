class_name FireHandAttack
extends BattleAttack
## Hands sweep along a random side of the box and drop fireballs that fly at the soul.

const HAND: PackedScene = preload("res://Instances/Projectiles/hand.tscn")
const COUNT: int = 20
const GAP: float = 1.0
const INSET: float = 30.0


func _perform() -> void:
	for i: int in COUNT:
		_send_hand(randi() % 4)
		await wait(GAP)
	await wait(GAP)


func _send_hand(side: int) -> void:
	var area: Rect2 = box.get_rect()
	var inner: Rect2 = area.grow(-INSET)
	var reach: Vector2 = area.size - Vector2(INSET, INSET)
	var hand: FireHand = HAND.instantiate()
	hand.target = soul
	match side:
		0:
			hand.position = inner.position
			hand.sweep = Vector2(reach.x, 0.0)
		1:
			hand.position = Vector2(inner.end.x, inner.position.y)
			hand.sweep = Vector2(0.0, reach.y)
		2:
			hand.position = inner.end
			hand.sweep = Vector2(-reach.x, 0.0)
		3:
			hand.position = Vector2(inner.position.x, inner.end.y)
			hand.sweep = Vector2(0.0, -reach.y)
	add_child(hand)
