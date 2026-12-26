class_name PerseveranceForm
extends SoulForm
## Purple: walks along three webs and hops from one to the next.

const HOP_TIME: float = 0.1

@warning_ignore("integer_division")
var _web: int = BattleBox.WEB_COUNT / 2
var _hop: Tween


func enter() -> void:
	soul.box.show_webs()


func exit() -> void:
	if _hop != null:
		_hop.kill()
	soul.box.hide_webs()


func move(_delta: float) -> void:
	soul.velocity = Vector2(signf(Input.get_axis(&"left", &"right")) * SPEED, 0.0)
	soul.move_and_slide()


func handle_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"up"):
		_hop_to(_web - 1)
	elif event.is_action_pressed(&"down"):
		_hop_to(_web + 1)


func _hop_to(web: int) -> void:
	if web < 0 or web >= BattleBox.WEB_COUNT:
		return
	_web = web
	if _hop != null:
		_hop.kill()
	_hop = soul.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_hop.tween_property(soul, ^"position:y", soul.box.web_y(web), HOP_TIME)
