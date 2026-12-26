class_name SwirlAttack
extends BattleAttack

const SWIRL: PackedScene = preload("res://Instances/Projectiles/swirl.tscn")
const COUNT: int = 15
const GAP: float = 1.5
const LAST_WAIT: float = 2.0


func _perform() -> void:
	for i: int in COUNT:
		var swirl: Swirl = SWIRL.instantiate()
		swirl.position = soul.position
		add_child(swirl)
		await wait(GAP)
	await wait(LAST_WAIT)
