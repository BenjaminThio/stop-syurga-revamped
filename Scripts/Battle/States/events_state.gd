class_name EventsState
extends BattleState
## Works through an [EventSequence], then goes where the sequence points.


func enter(payload: Variant) -> void:
	var sequence: EventSequence = payload
	await sequence.run(battle)
	machine.go(sequence.next_state)
