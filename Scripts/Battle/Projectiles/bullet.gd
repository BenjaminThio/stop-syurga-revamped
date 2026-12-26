class_name Bullet
extends Area2D
## Fired upwards by the yellow soul.

const SPEED: float = 350.0


func _init() -> void:
	collision_layer = 0
	collision_mask = HitBox.TARGET_LAYER
	monitorable = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	position.y -= SPEED * delta
	if position.y < -20.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	var target: HitBox = area as HitBox
	# Two overlapping targets report in the same tick. One bullet only ever hits one of them.
	if target == null or not target.stops_bullets or is_queued_for_deletion():
		return
	queue_free()
	target.shot.emit()
