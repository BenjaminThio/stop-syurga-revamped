class_name FightState
extends BattleState
## The player attacks.

const DAMAGE_METER: PackedScene = preload("res://Instances/Battle/damage_meter.tscn")
const SLASH: PackedScene = preload("res://Instances/Battle/slash.tscn")
const MAX_DAMAGE: int = 1700
const MIN_DAMAGE: int = 170
const HIT_PAUSE: float = 1.7
const DEATH_PAUSE: float = 1.5

var _meter: DamageMeter


func enter(_payload: Variant) -> void:
	battle.soul.hide()
	battle.actions.deactivate()
	_meter = DAMAGE_METER.instantiate()
	_meter.stopped.connect(_on_stopped)
	_meter.missed.connect(_on_missed)
	battle.add_child(_meter)


func _on_missed() -> void:
	battle.villain.show_miss()
	_meter.vanish()
	machine.go(Battle.ENEMY_TURN)


func _on_stopped(accuracy: float) -> void:
	var damage: int = maxi(roundi(accuracy * MAX_DAMAGE), MIN_DAMAGE)
	var slash: Slash = SLASH.instantiate()
	battle.villain.add_child(slash)
	await slash.animation_finished
	if damage == MAX_DAMAGE:
		_celebrate_perfect_hit()
	battle.villain.take_hit(damage, battle.is_endless())
	if battle.villain.health.is_depleted():
		Audio.stop_music()
	await Wait.seconds(self, HIT_PAUSE)
	_meter.vanish()
	battle.villain.recover_from_hit()
	if not battle.villain.health.is_depleted():
		battle.villain.is_spinning = true
		machine.go(Battle.ENEMY_TURN)
		return
	await Wait.seconds(self, DEATH_PAUSE)
	_defeat_villain()


func _celebrate_perfect_hit() -> void:
	battle.flash(Color.WHITE)
	battle.camera.shake(12.0, 0.4)
	if Session.is_story_mode():
		Save.profile.perfect_hits += 1
		Save.write()


func _defeat_villain() -> void:
	if not Session.is_story_mode():
		machine.go(Battle.VICTORY)
		return
	Save.profile.victories += 1
	Save.write()
	battle.play(EventSequence.new().speak(Lang.lines("DEFEATED"), true).then(Battle.VICTORY))
