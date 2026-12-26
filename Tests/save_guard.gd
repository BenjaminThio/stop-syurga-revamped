class_name SaveGuard
extends RefCounted
## Tests win battles and choose names. With this they use their own save file, and their scores stay
## out of the real ranking, no matter how a test ends.

## Several tests can run at the same time.
var _path: String = "user://test_%d.save" % OS.get_process_id()


func _init() -> void:
	Save.save_path = _path
	Leaderboard.client.url = "http://no.ranking.in.tests.invalid"
	Leaderboard.client.write_key = LeaderboardConfig.NO_WRITE_KEY


func clean_up() -> void:
	for path: String in [_path, _path + ".tmp"] as Array[String]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
