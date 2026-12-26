class_name OpeningState
extends BattleState
## The screen of the battle appears around the soul, and the villain says something before the music
## starts.

const FADE_TIME: float = 0.4
const PAUSE: float = 0.6
const SETTLE_TIME: float = 0.05


func enter(_payload: Variant) -> void:
	# Exactly where the encounter scene has just left it.
	battle.soul.teleport(BattleLayout.SOUL_POSITION)
	battle.soul.show()
	battle.actions.light_up()
	await _fade_in([battle.box, battle.stats, battle.actions])
	await Wait.seconds(self, PAUSE)
	battle.play(EventSequence.new()
			.speak(Lang.lines("BATTLE_OPENING"))
			.do(battle.play_music)
			.then(Battle.ACTION_SELECT))


func _fade_in(items: Array[CanvasItem]) -> void:
	for item: CanvasItem in items:
		item.modulate.a = 0.0
	# The first frames of a scene take longer. The fade would jump.
	await Wait.seconds(self, SETTLE_TIME)
	var tween: Tween = create_tween().set_parallel()
	for item: CanvasItem in items:
		tween.tween_property(item, ^"modulate:a", 1.0, FADE_TIME)
	await tween.finished
