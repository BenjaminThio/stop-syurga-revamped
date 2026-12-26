extends Node
## Checks the online ranking against [FakeLeaderboard]: sending records, all errors, and the screen.
##
## godot --path . res://Tests/leaderboard_test.tscn

const OFFLINE: String = "http://this.does.not.exist.invalid"

var _failures: PackedStringArray = []
var _checks: int = 0
var _save_guard: SaveGuard = SaveGuard.new()
var _server: FakeLeaderboard

var _record: LeaderboardRecord:
	get:
		return Save.leaderboard


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_reading_lines()
	await _test_first_record()
	await _test_better_records()
	await _test_deleted_line()
	await _test_problems()
	await _test_lost_answer()
	await _test_silent_server()
	await _test_pages()
	await _test_without_key()
	_test_save_file()
	await _test_screen()
	await _test_screen_problems()
	await _test_screen_and_records()
	await _test_long_texts()
	for failure: String in _failures:
		print("FAILED ", failure)
	print("LEADERBOARD TEST: %d checks, %d failures" % [_checks, _failures.size()])
	_save_guard.clean_up()
	get_tree().quit(mini(_failures.size(), 1))


func _test_reading_lines() -> void:
	_expect(LeaderboardEntry.parse_date("Tue, 28 Oct 2025 07:00:12 GMT") == 1761634812, "reads the date")
	_expect(LeaderboardEntry.parse_date("yesterday") == 0 and LeaderboardEntry.parse_date("") == 0, "and survives a wrong one")
	for pair: Array in [[0, "0"], [999, "999"], [1000, "1,000"], [10300, "10,300"], [1234567, "1,234,567"], [-1500, "-1,500"]]:
		_expect(_is(LeaderboardEntry.format_number(pair[0] as int), pair[1]), "writes %s" % pair[1])
	_expect(LeaderboardEntry.clean_name(" A\nB\t\u202eC ") == "ABC", "a name cannot leave its line: %s" % LeaderboardEntry.clean_name(" A\nB\t\u202eC "))
	_expect(LeaderboardEntry.clean_name("A\u2028B\u2029C\u0085D") == "ABCD", "not even with rare line breaks")
	_expect(LeaderboardEntry.clean_name("\u200b ") == "?", "an invisible name is visible")
	for broken: Variant in [null, 3, [], {}, {"id": "a", "name": "b", "score": "5", "rank": 1.0}, {"id": 1.0, "name": "b", "score": 5.0, "rank": 1.0}] as Array:
		_expect(LeaderboardEntry.parse(broken) == null, "ignores " + str(broken))


func _test_first_record() -> void:
	_start_over()
	_server.add_player("Frisk", 20000)
	await _win(10100)
	_expect(_server.count("POST") == 1 and _server.count("GET") == 0, "one request for one victory")
	var sent: Dictionary = _server.requests[0]
	_expect(_is(sent["key"], FakeLeaderboard.KEY), "the key is in the header")
	var parameters: Dictionary = sent["parameters"]
	_expect(_is(parameters["appId"], FakeLeaderboard.APP_ID) and _is(parameters["name"], "Chara") and _is(parameters["score"], 10100.0), "sends name and EXP")
	_expect(not parameters.has("playerId"), "a new player has no id")
	_expect(_record.leaderboard_player_id == "player-2" and _record.submitted_exp == 10100 and _record.last_rank == 2, "remembers its line")
	_expect(_record.unanswered.is_empty(), "and nothing is open")


func _test_better_records() -> void:
	await _win(10200)
	_expect(_server.players.size() == 2 and _is(_server.players[1]["score"], 10200), "the same line is changed")
	_expect(_is((_server.requests[1]["parameters"] as Dictionary)["playerId"], "player-2"), "with the saved id")
	await _win(10200)
	await _win(10100)
	_expect(_server.requests.size() == 2, "nothing is sent without a new record")
	Save.start_new_game("Asriel")
	_expect(_record.leaderboard_player_id == "player-2" and _record.highest_exp == 10200, "a reset keeps the record")
	await _win(10100, "Asriel")
	_expect(_server.requests.size() == 2, "a worse run after it is not sent")
	await _win(10300, "Asriel")
	_expect(_server.players.size() == 2 and _is(_server.players[1]["name"], "Asriel") and _is(_server.players[1]["score"], 10300), "a better one is, with its name")
	_server.delay = 0.2
	Leaderboard.report(_profile(10400))
	await _wait(0.05)
	Leaderboard.report(_profile(10500))
	await _until_sent()
	_server.delay = 0.0
	_expect(_server.players.size() == 2 and _is(_server.players[1]["score"], 10500) and _record.submitted_exp == 10500, "a record during a submission is sent after it")


func _test_deleted_line() -> void:
	_server.players.remove_at(1)
	await _win(10600)
	_expect(_server.players.size() == 2 and _is(_server.players[1]["score"], 10600), "a deleted line is written again")
	_expect(_record.leaderboard_player_id == "player-3", "with a new id")
	Leaderboard.client.app_id = "gone"
	await _win(10700)
	_expect(Leaderboard.problem == LasmaAnswer.Problem.NOT_FOUND and _record.leaderboard_player_id == "player-3", "a missing app does not cost the id")
	Leaderboard.client.app_id = FakeLeaderboard.APP_ID
	await _send_again()
	_expect(_server.players.size() == 2 and _record.submitted_exp == 10700, "and the record follows later")


func _test_problems() -> void:
	_start_over()
	var expected: Dictionary[int, LasmaAnswer.Problem] = {
		401: LasmaAnswer.Problem.WRONG_KEY, 403: LasmaAnswer.Problem.CLOSED, 404: LasmaAnswer.Problem.NOT_FOUND,
		400: LasmaAnswer.Problem.SERVER_ERROR, 500: LasmaAnswer.Problem.SERVER_ERROR,
	}
	var experience: int = 10100
	for status: int in expected:
		_server.forced_status = status
		await _win(experience)
		_expect(Leaderboard.problem == expected[status] and _record.is_pending(), "%d keeps the record for later" % status)
		var page: LasmaAnswer = await Leaderboard.client.fetch()
		_expect(page.problem == expected[status] and page.entries.is_empty(), "%d is also understood when reading" % status)
		experience += 100
	_server.forced_status = 0
	await _send_again()
	_expect(_server.players.size() == 1 and _record.submitted_exp == experience - 100, "one line after five failures")
	_server.forced_body = "<html>Please log in to this hotel</html>"
	_expect((await Leaderboard.client.fetch()).problem == LasmaAnswer.Problem.SERVER_ERROR, "a web page is not a ranking")
	_server.forced_body = "[1, {\"id\": \"x\"}, {\"id\": \"y\", \"name\": \"Y\", \"score\": 5, \"rank\": 1}]"
	_expect((await Leaderboard.client.fetch()).entries.size() == 1, "broken lines are left out")
	_server.forced_body = ""
	_server.forced_status = 429
	var refused: LasmaAnswer = await Leaderboard.client.fetch()
	_expect(refused.problem == LasmaAnswer.Problem.TOO_MANY_REQUESTS and refused.retry_after == 2, "reads how long to wait")
	_server.forced_status = 0
	var before: int = _server.requests.size()
	refused = await Leaderboard.client.fetch()
	_expect(refused.problem == LasmaAnswer.Problem.TOO_MANY_REQUESTS and _server.requests.size() == before, "and does not even ask before")
	await _win(experience)
	_expect(not _record.is_pending(), "writing is counted separately")
	await _wait(2.1)
	_expect((await Leaderboard.client.fetch()).is_ok(), "asks again afterwards")
	Leaderboard.client.url = OFFLINE
	_expect((await Leaderboard.client.fetch()).problem == LasmaAnswer.Problem.NO_CONNECTION, "no connection")
	_server.use()


## The worst case: the server has added the player, but the game never hears of it.
func _test_lost_answer() -> void:
	_start_over()
	for i: int in 150:
		_server.add_player("Chara" if i % 2 == 0 else "Sans", 10100 + i % 3 * 100)
	for player: Dictionary in _server.players:
		player["time"] -= 5000
	_server.loses_answers = true
	await _win(10100)
	_expect(_server.players.size() == 151 and _record.is_pending() and not _record.unanswered.is_empty(), "the answer is lost")
	_server.loses_answers = false
	_record.improve(10200, "Chara")
	await _send_again()
	_expect(_server.players.size() == 151, "the player is not added again")
	_expect(_record.leaderboard_player_id == "player-151" and _is(_server.players[150]["score"], 10200), "but found: %s" % _record.leaderboard_player_id)
	_start_over()
	Leaderboard.client.url = OFFLINE
	await _win(10100)
	_expect(_record.unanswered.is_empty(), "without a connection nothing can get lost")
	_server.use()
	_record.unanswered = {"name": "Chara", "score": 10100, "time": 5}
	await _send_again()
	_expect(_server.players.size() == 1 and not _record.is_pending(), "a line that was never written is added")
	_start_over()
	_server.clock_offset = 8 * 3600
	_server.loses_answers = true
	await _win(10100)
	_server.loses_answers = false
	await _send_again()
	_expect(_server.players.size() == 1 and not _record.is_pending(), "found although the clocks are 8 hours apart")
	_start_over()
	await _win(10100, "A name that is far too long for this server")
	_expect((_server.players[0]["name"] as String).length() == 30, "a long name is cut")


## The connection is there, but nothing comes back. The game has to go on.
func _test_silent_server() -> void:
	_start_over()
	_server.is_silent = true
	Leaderboard.client.timeout = 0.5
	var start: int = Time.get_ticks_msec()
	Leaderboard.report(_profile(10100))
	var slowest: int = 0
	var frames: int = 0
	await get_tree().process_frame
	while Leaderboard.is_submitting:
		var before: int = Time.get_ticks_msec()
		await get_tree().process_frame
		slowest = maxi(slowest, Time.get_ticks_msec() - before)
		frames += 1
	var needed: int = Time.get_ticks_msec() - start
	_expect(needed > 400 and needed < 1500, "gives up after the timeout: %d ms" % needed)
	_expect(frames > 20 and slowest < 200, "the picture does not stop meanwhile: %d frames, %d ms" % [frames, slowest])
	_expect(Leaderboard.problem == LasmaAnswer.Problem.NO_CONNECTION and not _record.unanswered.is_empty(), "and remembers that the line may exist")
	Leaderboard.client.timeout = 10.0


func _test_pages() -> void:
	_start_over()
	_expect((await Leaderboard.client.fetch()).entries.is_empty(), "an empty ranking is not an error")
	for i: int in 120:
		_server.add_player("P%d" % i, i)
	var cursor: String = ""
	var ranks: Array[int] = []
	for page: int in 3:
		var answer: LasmaAnswer = await Leaderboard.client.fetch(cursor)
		cursor = answer.next_cursor
		_expect(cursor.is_empty() == (page == 2), "only the last page has no cursor")
		for entry: LeaderboardEntry in answer.entries:
			ranks.append(entry.rank)
	_expect(ranks == Array(range(1, 121), TYPE_INT, &"", null), "three pages have all 120 players in order")


func _test_without_key() -> void:
	_start_over()
	Leaderboard.client.write_key = LeaderboardConfig.NO_WRITE_KEY
	await _win(10100)
	_expect(_server.requests.is_empty() and _record.is_pending(), "without a key nothing is sent")


func _test_save_file() -> void:
	_record.leaderboard_player_id = "abc"
	Save.write()
	_record.leaderboard_player_id = ""
	_record.highest_exp = 0
	Save._load()
	_expect(_record.leaderboard_player_id == "abc" and _record.highest_exp == 10100, "the save file keeps the record")
	DirAccess.rename_absolute(Save.save_path, Save.save_path + ".tmp")
	_record.leaderboard_player_id = ""
	Save._load()
	_expect(_record.leaderboard_player_id == "abc", "it is also found when only the temporary file is left")
	Save.write()
	Save.leaderboard = LeaderboardRecord.new()
	Save._apply({"profile": null, "settings": 5, "leaderboard": {"highest_exp": 10400, "unanswered": {"name": "A", "score": "many"}}})
	_expect(_record.highest_exp == 10400 and _record.unanswered.is_empty(), "damaged parts do not take the others along")
	Save.leaderboard = LeaderboardRecord.new()
	Save._apply({"profile": {"name": "Old", "experience": 10900, "victories": 9}})
	_expect(_record.highest_exp == 10900 and _record.player_name == "Old", "older save files bring their EXP along")
	Save.leaderboard = LeaderboardRecord.new()
	Save._apply({"profile": {"name": "New", "experience": 10000}})
	_expect(_record.highest_exp == 0, "but not before the first victory")


func _test_screen() -> void:
	_start_over()
	for i: int in 120:
		_server.add_player("P%d" % i, 10000 + i)
	_record.improve(10033, "P33")
	_record.confirm(LeaderboardEntry.parse(_server._sorted()[86]), 10033)
	var panel: LeaderboardPanel = await _open_menu()
	_server.delay = 0.2
	await _press(&"accept")
	_expect(panel.visible and panel._view == LeaderboardPanel.View.LOADING and panel._heart.is_visible_in_tree(), "a heart beats while loading")
	var heart: LoadingHeart = panel._heart.get_child(0)
	_expect(heart.global_position.distance_to(Vector2(576.0, 280.0)) < 40.0, "in the middle: %s" % heart.global_position)
	_expect(panel._refresh_button.disabled, "nobody can ask twice")
	await _press(&"accept")
	await _wait(0.4)
	_expect(_server.count("GET") == 1, "not with the key either")
	_expect(panel._view == LeaderboardPanel.View.LIST and panel._list.count() == 50, "50 players")
	var first: LeaderboardRow = _rows(panel)[0]
	_expect(first._rank.text == "#1" and first._name.text == "P119" and first._score.text == "10,119", "the best one is on top")
	_expect(first._badge.theme_type_variation == &"GoldBadge" and _rows(panel)[3]._badge.theme_type_variation == &"PlainBadge", "with a golden badge")
	_expect(_bar_rank(panel) == "#87", "the last known place is shown: %s" % _bar_rank(panel))
	_record.last_rank = 20
	panel._refresh_own_line()
	_expect(_bar_rank(panel) == "50+", "a place that cannot be true any more is not shown")
	var before: int = panel._scroll.scroll_vertical
	await _press(&"down")
	await _wait(0.5)
	_expect(panel._scroll.scroll_vertical - before == 56, "one press is one line: %d" % (panel._scroll.scroll_vertical - before))
	await _press(&"up")
	await _wait(0.5)
	_expect(panel._scroll.scroll_vertical == 0, "and back")
	_send(&"down", true)
	await _wait(3.5)
	_send(&"down", false)
	_expect(_server.count("GET") == 2 and panel._list.count() == 100, "the next page comes when the end is near: %d" % panel._list.count())
	_expect((_server.requests[1]["parameters"] as Dictionary).has("cursor"), "with the cursor")
	_expect(_bar_rank(panel) == "#87", "the own line is loaded now")
	panel._scroll.scroll_vertical = 86 * 56
	await _wait(0.1)
	var ranks: Array = _rows(panel).map(func(row: LeaderboardRow) -> String: return row._rank.text)
	_expect(ranks == range(87, 87 + ranks.size()).map(func(rank: int) -> String: return "#%d" % rank) and ranks.size() == 9, "the rows are reused in order: %s" % str(ranks))
	var own: Array[LeaderboardRow] = _rows(panel).filter(func(row: LeaderboardRow) -> bool: return row._you.visible)
	_expect(own.size() == 1 and own[0]._name.text == "P33" and own[0].theme_type_variation == &"OwnRow", "and stands out")
	_server.forced_status = 500
	panel._scroll.scroll_vertical = 100000
	await _wait(0.5)
	_expect(_server.count("GET") == 3 and panel._more_button.text == "LEADERBOARD_RETRY", "a failed page can be tried again")
	_expect(panel._list.count() == 100, "the others stay")
	await _wait(0.5)
	_expect(_server.count("GET") == 3, "it does not try by itself for ever")
	_server.forced_status = 429
	await _press(&"accept")
	await _wait(0.4)
	_expect(panel._more_button.disabled and panel._more_button.text.contains("2"), "counts down there, too: %s" % panel._more_button.text)
	await _press(&"accept")
	_expect(_server.count("GET") == 4, "and does not ask before")
	_server.forced_status = 0
	await _wait(2.1)
	_expect(not panel._more_button.disabled and panel._more_button.text == "LEADERBOARD_RETRY", "then it can be tried again")
	await _press(&"accept")
	await _wait(0.5)
	_expect(panel._list.count() == 120 and not panel._more_button.visible, "all 120 players, and no button for more")
	await _press(&"accept")
	await _wait(0.5)
	_expect(panel._list.count() == 50 and panel._scroll.scroll_vertical == 0, "refresh starts at the top")
	panel._scroll.scroll_vertical = 100000
	_server.forced_status = 500
	await _wait(0.5)
	_server.forced_status = 0
	panel._scroll.scroll_vertical = 0
	await _wait(0.1)
	_expect(panel._has_failed_to_load_more, "the next page has failed again")
	await _press(&"accept")
	_expect(panel._view == LeaderboardPanel.View.LOADING, "but at the top the key still means refresh")
	await _wait(0.4)
	await _press(&"accept")
	await _press(&"cancel")
	_expect(not panel.visible and not Controls.way_back.is_valid(), "closes while loading")
	await _wait(0.4)
	_expect(panel._list.count() == 0, "the late answer does no harm")
	var menu: ChoiceMenu = get_tree().current_scene.get_node(^"%Menu")
	_expect(menu.is_active and menu.index == 4, "the menu is back where it was")
	await _press(&"accept")
	_expect(panel.visible, "opens again")
	get_tree().change_scene_to_file(Scenes.LOGO)
	await get_tree().scene_changed
	await _wait(0.4)
	Controls.way_back = Callable()


func _test_screen_problems() -> void:
	_start_over()
	var panel: LeaderboardPanel = await _open_menu()
	await _press(&"accept")
	await _wait(0.2)
	_expect(panel._view == LeaderboardPanel.View.EMPTY and panel._your_rank._hint.visible, "an empty ranking invites to play")
	for status: int in [401, 403, 404, 500]:
		_server.forced_status = status
		await _press(&"accept")
		await _wait(0.2)
		_expect(panel._view == LeaderboardPanel.View.FAILED and panel._retry_button.is_visible_in_tree() and not panel._retry_button.disabled, "%d can be tried again" % status)
		_expect(not panel._message_text.text.begins_with("LEADERBOARD_"), "%d has a text" % status)
	_server.forced_status = 429
	panel._retry_button.pressed.emit()
	await _wait(0.2)
	_expect(panel._retry_button.disabled and panel._message_text.text.contains("2 s"), "waits as long as the server wants: %s" % panel._message_text.text)
	_server.forced_status = 0
	var asked: int = _server.requests.size()
	await _press(&"accept")
	_expect(_server.requests.size() == asked and panel._view == LeaderboardPanel.View.FAILED, "not even with the key")
	await _wait(2.1)
	_expect(not panel._retry_button.disabled, "then the button works again")
	_server.add_player("Frisk", 1)
	await _press(&"accept")
	await _wait(0.2)
	_expect(panel._view == LeaderboardPanel.View.LIST, "and the list is there")
	Leaderboard.client.url = OFFLINE
	await _press(&"accept")
	await _wait(0.5)
	_expect(panel._view == LeaderboardPanel.View.FAILED and panel._list.count() == 0, "offline")
	_server.use()
	await _press(&"cancel")


func _test_screen_and_records() -> void:
	_start_over()
	_server.add_player("Frisk", 10500)
	_record.improve(10200, "Chara")
	var panel: LeaderboardPanel = await _open_menu()
	await _press(&"accept")
	await _wait(0.6)
	_expect(_server.players.size() == 2 and _bar_rank(panel) == "#2" and panel._list.count() == 2, "a waiting record is sent when the screen opens")
	_expect(not panel._your_rank._status.visible, "nothing is missing")
	await _press(&"cancel")
	_record.improve(10900, "Chara")
	_server.forced_status = 500
	await _press(&"accept")
	await _wait(0.3)
	_expect(panel._your_rank._status.visible and panel._your_rank._row._score.text == "10,900", "says when it could not be sent")
	_server.forced_status = 0
	await _press(&"cancel")
	await _press(&"accept")
	await _wait(0.6)
	_expect(_bar_rank(panel) == "#1" and not panel._your_rank._status.visible and _server.players.size() == 2, "until it worked")
	_expect(_is(_server.requests[-1]["method"], "GET") and _is(_server.requests[-2]["method"], "POST"), "and the list was loaded only once after it")
	for i: int in 40:
		_server.add_player("P%d" % i, i)
	await _press(&"accept")
	await _wait(0.4)
	panel._scroll.scroll_vertical = 500
	_server.add_player("Sans", 20000)
	Leaderboard.report(_profile(11000))
	await _until_sent()
	await _wait(0.3)
	_expect(panel._scroll.scroll_vertical == 500 and panel._your_rank._row._score.text == "11,000", "a reader keeps the place")
	_expect(_bar_rank(panel) == "#2", "and sees the new rank, not the one of the old list: %s" % _bar_rank(panel))
	await _press(&"cancel")


## The frame is narrow on an old phone, and its texts must not push it below the buttons.
func _test_long_texts() -> void:
	_start_over()
	var panel: LeaderboardPanel = await _open_menu()
	await _press(&"accept")
	for index: int in Lang.LOCALES.size():
		Lang.index = index
		for problem: LasmaAnswer.Problem in LeaderboardPanel.MESSAGES:
			panel._show_problem(LasmaAnswer.from_problem(problem, 3000))
			panel._frame.size.x = 484.0
			await get_tree().process_frame
			await get_tree().process_frame
			_expect(panel._frame.size == Vector2(484.0, 600.0), "%s fits: %s" % [Lang.locale, panel._frame.size])
	Lang.index = 0
	await _press(&"cancel")


func _open_menu() -> LeaderboardPanel:
	get_tree().current_scene = null
	get_tree().change_scene_to_file(Scenes.MAIN_MENU)
	await get_tree().scene_changed
	await _wait(0.1)
	(get_tree().current_scene.get_node(^"%Menu") as ChoiceMenu).select(4)
	return get_tree().current_scene.get_node(^"%Leaderboard")


## The visible rows from top to bottom.
func _rows(panel: LeaderboardPanel) -> Array[LeaderboardRow]:
	var rows: Array[LeaderboardRow] = panel._list._rows.filter(func(row: LeaderboardRow) -> bool: return row.visible)
	rows.sort_custom(func(a: LeaderboardRow, b: LeaderboardRow) -> bool: return a.position.y < b.position.y)
	return rows


func _bar_rank(panel: LeaderboardPanel) -> String:
	return panel._your_rank._row._rank.text


func _press(action: StringName) -> void:
	_send(action, true)
	await _wait(0.05)
	_send(action, false)
	await _wait(0.05)


func _send(action: StringName, is_pressed: bool) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = is_pressed
	Input.parse_input_event(event)


func _start_over() -> void:
	if _server != null:
		_server.queue_free()
	_server = FakeLeaderboard.new()
	add_child(_server)
	Save.leaderboard = LeaderboardRecord.new()
	Save.profile = PlayerProfile.new()


func _profile(experience: int, player_name: String = "Chara") -> PlayerProfile:
	var profile: PlayerProfile = PlayerProfile.new()
	profile.name = player_name
	profile.experience = experience
	return profile


func _win(experience: int, player_name: String = "Chara") -> void:
	Leaderboard.report(_profile(experience, player_name))
	await _until_sent()


func _send_again() -> void:
	Leaderboard.submit_pending()
	await _until_sent()


func _until_sent() -> void:
	await get_tree().process_frame
	while Leaderboard.is_submitting:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _is(value: Variant, expected: Variant) -> bool:
	return value == expected


func _expect(is_true: bool, what: String) -> void:
	_checks += 1
	if not is_true:
		_failures.append(what)
