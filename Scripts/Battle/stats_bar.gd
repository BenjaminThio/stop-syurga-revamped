class_name StatsBar
extends HBoxContainer
## Name, level and health below the box.

const DRAIN_TIME: float = 0.25

var _health: Health
var _tween: Tween

@onready var _name: LocalizedLabel = $Name
@onready var _level: LocalizedLabel = $Level
@onready var _bar: ProgressBar = $Bar
@onready var _value: Label = $Value


func track(health: Health) -> void:
	_health = health
	_name.text = Save.profile.name
	_bar.max_value = health.maximum
	_bar.value = health.current
	health.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_level.show_text(&"STAT_LEVEL", {"level": Save.profile.level()})
	_value.text = "%d / %d" % [_health.current, _health.maximum]
	_bar.max_value = _health.maximum
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_bar, ^"value", _health.current, DRAIN_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
