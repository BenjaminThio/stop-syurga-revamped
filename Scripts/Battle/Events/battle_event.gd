@abstract
class_name BattleEvent
extends RefCounted
## One step of an [EventSequence]: something is told, said or done.


## Runs until the event is over.
@abstract func run(battle: Battle) -> void
