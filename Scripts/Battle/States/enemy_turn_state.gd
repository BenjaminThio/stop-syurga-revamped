class_name EnemyTurnState
extends BattleState
## The villain attacks and the player dodges.

var _attack: BattleAttack


func enter(_payload: Variant) -> void:
	var spec: AttackSpec = AttackCatalog.at(battle.next_attack)
	battle.narrator.clear()
	battle.actions.deactivate()
	battle.villain.fade_to(0.5)
	battle.soul.hide()
	await battle.box.change_area(spec.box_area)
	battle.soul.teleport(battle.box.center())
	battle.soul.show()
	battle.soul.change_form(spec.soul_form)
	battle.soul.enemy_attack = battle.villain.attack
	battle.soul.is_in_control = true
	_attack = spec.create.call()
	_attack.soul = battle.soul
	_attack.box = battle.box
	battle.arena.add_child(_attack)
	await _attack.run(spec.lead_in)
	# The last bullet can hit in the same tick. Then the game over state is on its way already.
	if battle.soul.health.is_depleted():
		return
	battle.advance_attack()
	machine.go(Battle.ACTION_SELECT)


## Also called when the player dies in the middle of the attack.
func exit() -> void:
	battle.soul.is_in_control = false
	battle.villain.fade_to(1.0)
	_attack.queue_free()
