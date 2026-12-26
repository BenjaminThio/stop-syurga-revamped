class_name GameOverState
extends BattleState


func enter(_payload: Variant) -> void:
	Audio.stop_music()
	if Session.is_story_mode():
		Save.profile.deaths += 1
		Save.write()
	battle.hide_everything_but_soul()
	await battle.soul.shatter()
	await battle.game_over.run()
	Scenes.change(Scenes.MAIN_MENU, Scenes.Style.FADE, 0.5)
