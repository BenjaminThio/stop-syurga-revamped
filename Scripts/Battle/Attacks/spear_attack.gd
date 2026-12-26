@abstract
class_name SpearAttack
extends BattleAttack
## Shared by all attacks on the green soul.

enum Type { RED, YELLOW }

const RED_SPEAR: PackedScene = preload("res://Instances/Projectiles/spear.tscn")
const YELLOW_SPEAR: PackedScene = preload("res://Instances/Projectiles/yellow_spear.tscn")
const DIRECTIONS: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]

var _spears: Array[Spear] = []


## Spears measure their distance from here.
func _ready() -> void:
	position = soul.position


## [param flight] is where the spear is going, so the shield has to point the other way.
func throw(type: Type, flight: Vector2, speed: float) -> void:
	var spear: Spear = (RED_SPEAR if type == Type.RED else YELLOW_SPEAR).instantiate()
	spear.launch(flight, speed)
	spear.hit.connect(spear.queue_free)
	spear.tree_exited.connect(_on_spear_gone.bind(spear))
	_spears.append(spear)
	add_child(spear)
	_mark_next()


func _on_spear_gone(spear: Spear) -> void:
	_spears.erase(spear)
	_mark_next()


func _mark_next() -> void:
	if not _spears.is_empty() and is_inside_tree():
		_spears[0].mark_as_next()
