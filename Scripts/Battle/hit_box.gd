class_name HitBox
extends Area2D
## Anything that hurts the soul, stops its bullets, or both.
##
## Hit boxes never look for the soul. The soul asks its own area once per physics tick what it
## touches, so a hundred bullets cost one query instead of a hundred.

## The soul touches it. Also sent while the soul cannot be hurt, so a spear that reaches the soul
## always disappears.
@warning_ignore("unused_signal")
signal hit
## One of the soul's bullets struck it.
@warning_ignore("unused_signal")
signal shot

enum Kind {
	WHITE,  ## Always hurts.
	BLUE,   ## Hurts only while the soul moves.
	ORANGE, ## Hurts only while the soul stands still.
}

const COLORS: Dictionary[Kind, Color] = {
	Kind.WHITE: Color.WHITE,
	Kind.BLUE: Color(0.08, 0.66, 1.0),
	Kind.ORANGE: Color(1.0, 0.64, 0.24),
}

const ATTACK_LAYER: int = 1 << 2
const TARGET_LAYER: int = 1 << 3

@export var kind: Kind = Kind.WHITE:
	set(value):
		kind = value
		_apply_kind()
## Multiplied with the attack value of the villain.
@export var damage_multiplier: int = 2
@export var hurts: bool = true:
	set(value):
		hurts = value
		_update_layers()
@export var stops_bullets: bool = false:
	set(value):
		stops_bullets = value
		_update_layers()


func _init() -> void:
	collision_mask = 0
	monitoring = false
	_update_layers()


func can_hurt(is_soul_moving: bool) -> bool:
	match kind:
		Kind.BLUE:
			return is_soul_moving
		Kind.ORANGE:
			return not is_soul_moving
	return true


## Lets go of a moving parent and stays at this spot of the screen.
func pin() -> void:
	var place: Vector2 = global_position
	top_level = true
	global_position = place


## Override to colour something else than the whole node.
func _apply_kind() -> void:
	modulate = COLORS[kind]


func _update_layers() -> void:
	collision_layer = (ATTACK_LAYER if hurts else 0) | (TARGET_LAYER if stops_bullets else 0)
