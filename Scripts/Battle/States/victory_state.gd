class_name VictoryState
extends BattleState


func enter(_payload: Variant) -> void:
	battle.villain.vaporize()
	var lines: PackedStringArray = [Lang.text(&"VICTORY_TITLE")]
	if Session.is_story_mode():
		lines.append_array(_collect_reward())
	battle.play(EventSequence.new().narrate_page(lines).then(Battle.LEAVE))


func _collect_reward() -> PackedStringArray:
	var villain: Villain = battle.villain
	var lines: PackedStringArray = [
		Lang.text(&"VICTORY_REWARD", {"exp": villain.reward_exp, "gold": villain.reward_gold}),
	]
	if Save.profile.gain(villain.reward_exp, villain.reward_gold):
		lines.append(Lang.text(&"VICTORY_LEVEL_UP"))
		battle.soul.health.raise_maximum(Save.profile.max_health())
		Audio.play(&"levelup")
	Leaderboard.report(Save.profile)
	Save.write()
	Session.is_walking_to_exit = true
	return lines
