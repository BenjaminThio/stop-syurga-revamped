class_name WalkHud
extends Control
## The hint and the distance counter at the top of the screen during a walk.

var _shown_distance: int = -1

## Classical Chinese counts in chi, so this is written next to the translations.
@onready var _units_per_metre: float = Lang.text(&"ENCOUNTER_UNITS_PER_METRE").to_float()
@onready var _hint: LocalizedLabel = $Hint
@onready var _distance: LocalizedLabel = $Distance


func _ready() -> void:
	_distance.hide()


func show_hint(has_flashlight: bool) -> void:
	_hint.show_text(&"ENCOUNTER_HINT_WALK_AND_LIGHT" if has_flashlight else &"ENCOUNTER_HINT_WALK", {
		"up": Controls.describe(&"up"),
		"flashlight": Controls.describe(&"flashlight"),
	})


func hide_hint() -> void:
	_hint.hide()


func show_distance(metres: float) -> void:
	hide_hint()
	_distance.show()
	var distance: int = roundi(metres * _units_per_metre)
	if distance != _shown_distance:
		_shown_distance = distance
		_distance.show_text(&"ENCOUNTER_DISTANCE", {"distance": distance})
