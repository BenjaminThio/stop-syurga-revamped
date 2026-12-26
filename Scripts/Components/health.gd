class_name Health
extends RefCounted
## Hit points. Used by the player and by the villain, so the rules exist only once.

signal changed
signal depleted

var maximum: int
var current: int


func _init(new_maximum: int) -> void:
	maximum = new_maximum
	current = new_maximum


func damage(amount: int) -> void:
	if is_depleted():
		return
	current = maxi(current - amount, 0)
	changed.emit()
	if is_depleted():
		depleted.emit()


## Returns how many points were really recovered.
func heal(amount: int) -> int:
	var before: int = current
	current = mini(current + amount, maximum)
	changed.emit()
	return current - before


func raise_maximum(new_maximum: int) -> void:
	maximum = new_maximum
	changed.emit()


func is_full() -> bool:
	return current >= maximum


func is_depleted() -> bool:
	return current <= 0
