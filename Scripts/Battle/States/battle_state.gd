@abstract
class_name BattleState
extends State
## A phase of the battle.

var battle: Battle


func _init(new_battle: Battle) -> void:
	battle = new_battle
