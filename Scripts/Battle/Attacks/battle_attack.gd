@abstract
class_name BattleAttack
extends Node2D
## One attack of the villain, from the first bullet to the last.
##
## Subclasses describe what happens in [method _perform], line by line, with [method wait] in
## between. Everything they spawn is a child of the attack, so freeing the attack at any moment,
## for example when the player dies, removes its bullets and stops its script.

signal _woken

var soul: Soul
var box: BattleBox
## Parent for things which are only visible inside of the box. Its origin is the corner of the box.
var boxed: Node2D = Node2D.new()

var _clock: float = 0.0
var _wake_up_at: float = 0.0


func _physics_process(delta: float) -> void:
	_clock += delta
	if _clock >= _wake_up_at:
		_woken.emit()


func _exit_tree() -> void:
	boxed.queue_free()


## Await it: returns when the attack is over.
func run(lead_in: float) -> void:
	box.content.add_child(boxed)
	await wait(lead_in)
	# The compiler only sees the empty declaration below, not the coroutines of the subclasses.
	@warning_ignore("redundant_await")
	await _perform()


@abstract func _perform() -> void


## Waits in game time. What one wait overshoots is taken from the next one, so long patterns keep
## their rhythm at every frame rate. The clock belongs to the attack, so it stops with it. Waiting
## for `get_tree().physics_frame` would still wake up an attack that has already left the tree.
func wait(seconds: float) -> void:
	_wake_up_at = maxf(_wake_up_at, _clock - get_physics_process_delta_time()) + seconds
	if _clock < _wake_up_at:
		await _woken
