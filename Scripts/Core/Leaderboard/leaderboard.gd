extends Node
## Autoload `Leaderboard`. Keeps the highest EXP of this player in the online ranking.
##
## The game never waits for it. A record that cannot be sent stays in the save file, and is sent
## after the next one or when the ranking is opened.

## A submission has ended. [member problem] tells how.
signal submission_finished

## When the answer to a first submission is lost, its line is looked for on so many pages.
const SEARCHED_PAGES: int = 10
const SEARCHED_PAGE_SIZE: int = 100
## How far the time on the line may be from the time of the submission, in seconds.
const CLOCK_TOLERANCE: int = 300

var client: LasmaClient = LasmaClient.new()
var is_submitting: bool = false
## Of the last submission.
var problem: LasmaAnswer.Problem = LasmaAnswer.Problem.NONE

var record: LeaderboardRecord:
	get:
		return Save.leaderboard


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(client)


## Call this when the EXP have grown, before the game is saved.
func report(profile: PlayerProfile) -> void:
	if record.improve(profile.experience, profile.name):
		submit_pending.call_deferred()


## Sends the record if the server does not know it yet.
func submit_pending() -> void:
	if is_submitting or not record.is_pending() or not client.can_submit():
		return
	is_submitting = true
	# There may be a new record as soon as the old one has been sent.
	while record.is_pending():
		var answer: LasmaAnswer = await _submit_record()
		problem = answer.problem
		Save.write()
		if not answer.is_ok():
			break
	is_submitting = false
	submission_finished.emit()


func is_own(entry: LeaderboardEntry) -> bool:
	return not record.leaderboard_player_id.is_empty() and entry.id == record.leaderboard_player_id


func _submit_record() -> LasmaAnswer:
	if not record.unanswered.is_empty():
		var search: LasmaAnswer = await _find_lost_line()
		if not search.is_ok():
			return search
	var score: int = record.highest_exp
	var player_name: String = LeaderboardEntry.clean_name(record.player_name.left(LeaderboardConfig.MAX_NAME_LENGTH))
	if not record.leaderboard_player_id.is_empty():
		var update: LasmaAnswer = await client.submit(player_name, score, record.leaderboard_player_id)
		if update.problem != LasmaAnswer.Problem.NOT_FOUND:
			if update.is_ok():
				record.confirm(update.own, score)
			return update
		# Somebody has deleted the line in the console, so it gets a new one.
	return await _add_line(player_name, score)


func _add_line(player_name: String, score: int) -> LasmaAnswer:
	# Written down first, because the player may also close the game before the answer comes.
	record.unanswered = {"name": player_name, "score": score, "time": roundi(Time.get_unix_time_from_system())}
	Save.write()
	var answer: LasmaAnswer = await client.submit(player_name, score)
	if answer.is_ok():
		record.confirm(answer.own, score)
	elif not answer.is_uncertain:
		record.unanswered = {}
	return answer


## Looks for the line of a submission that was never answered, and takes over its id.
func _find_lost_line() -> LasmaAnswer:
	var lost: Dictionary = record.unanswered
	var lost_score: int = lost.get("score", 0)
	var lost_time: int = lost.get("time", 0)
	var cursor: String = ""
	var answer: LasmaAnswer
	for page: int in SEARCHED_PAGES:
		answer = await client.fetch(cursor, SEARCHED_PAGE_SIZE)
		if not answer.is_ok():
			return answer
		if page == 0 and answer.server_time > 0:
			# The clock of this computer may be hours off.
			lost_time += answer.server_time - roundi(Time.get_unix_time_from_system())
		for entry: LeaderboardEntry in answer.entries:
			if entry.score == lost_score and entry.name == lost.get("name", "") and absi(entry.time - lost_time) <= CLOCK_TOLERANCE:
				record.confirm(entry, lost_score)
				return answer
		cursor = answer.next_cursor
		# The list is sorted. Below this score it cannot be any more.
		if cursor.is_empty() or answer.entries.is_empty() or answer.entries[-1].score < lost_score:
			break
	record.unanswered = {}
	return answer
