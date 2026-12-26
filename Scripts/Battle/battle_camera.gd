class_name BattleCamera
extends Camera2D
## The battle camera. Everything that makes an impact may shake it.

@onready var _shaker: Shaker = $Shaker


## Shakes the camera that is showing [param node], if there is one.
static func shake_current(node: Node, strength: float, duration: float) -> void:
	var camera: BattleCamera = node.get_viewport().get_camera_2d() as BattleCamera
	if camera != null:
		camera.shake(strength, duration)


func shake(strength: float, duration: float) -> void:
	_shaker.shake(strength, duration)
