class_name WhiteSpearsAttack
extends BattleAttack

const SPEAR: PackedScene = preload("res://Instances/Projectiles/white_spear.tscn")
const COUNT: int = 50
const GAP: float = 0.3
const LAST_WAIT: float = 3.0
## Around the box.
const SPAWN_POINTS: PackedVector2Array = [
	Vector2(408, 248), Vector2(736, 368), Vector2(768, 344), Vector2(408, 296), Vector2(392, 456),
	Vector2(352, 496), Vector2(376, 392), Vector2(368, 336), Vector2(760, 432), Vector2(728, 264),
	Vector2(768, 496), Vector2(736, 560), Vector2(464, 584), Vector2(400, 536), Vector2(648, 592),
	Vector2(592, 584), Vector2(720, 312), Vector2(680, 216), Vector2(608, 224), Vector2(568, 200),
	Vector2(488, 200),
]


func _perform() -> void:
	for i: int in COUNT:
		var spear: WhiteSpear = SPEAR.instantiate()
		spear.position = SPAWN_POINTS[randi() % SPAWN_POINTS.size()]
		spear.target = soul
		add_child(spear)
		await wait(GAP)
	await wait(LAST_WAIT)
