class_name RisingSpearsAttack
extends BattleAttack

const SPEAR: PackedScene = preload("res://Instances/Projectiles/rising_white_spear.tscn")
const COUNT: int = 30
const GAP: float = 0.5
const LAST_WAIT: float = 1.4
const FLOOR_Y: float = 112.0
const COLUMNS: PackedFloat32Array = [19.0, 43.0, 67.0]


func _perform() -> void:
	for i: int in COUNT:
		var spear: RisingSpear = SPEAR.instantiate()
		spear.position = Vector2(COLUMNS[randi() % COLUMNS.size()], FLOOR_Y)
		boxed.add_child(spear)
		await wait(GAP)
	await wait(LAST_WAIT)
