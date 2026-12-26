class_name DamageNumber
extends LocalizedLabel
## Hops once above the health bar of the villain.

const HOP: PackedVector2Array = [Vector2(0.3, -24.0), Vector2(0.3, 12.0), Vector2(0.3, 0.0)]


func pop_up(content: String, content_color: Color) -> void:
	text = content
	self_modulate = content_color
	var floor_y: float = position.y
	var tween: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	for hop: Vector2 in HOP:
		tween.tween_property(self, ^"position:y", floor_y + hop.y, hop.x)
