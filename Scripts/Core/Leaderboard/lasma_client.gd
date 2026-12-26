class_name LasmaClient
extends Node
## Speaks with the ranking service LASMA. It knows its addresses and rules, but nothing about this
## game: see the autoload `Leaderboard` for that.

## 100 players need about 20 KB.
const LARGEST_ANSWER: int = 256 * 1024

## Tests use their own small server instead.
var url: String = LeaderboardConfig.URL
var app_id: String = LeaderboardConfig.APP_ID
var write_key: String = LeaderboardConfig.WRITE_KEY
## Seconds until a silent server counts as "no connection".
var timeout: float = 10.0

## After "429 Too many requests" nothing is sent before this time, in milliseconds since the start.
## Reading and writing are counted separately.
var _reading_pauses_until: int = 0
var _writing_pauses_until: int = 0


func can_submit() -> bool:
	return write_key != LeaderboardConfig.NO_WRITE_KEY


## The first players, or those after the page that ended with [param cursor].
func fetch(cursor: String = "", limit: int = LeaderboardConfig.PAGE_SIZE) -> LasmaAnswer:
	var query: String = "?appId=%s&limit=%d" % [app_id.uri_encode(), limit]
	if not cursor.is_empty():
		query += "&cursor=" + cursor.uri_encode()
	return await _send(HTTPClient.METHOD_GET, query)


## Without [param player_id] this adds a player, even if there is one with the same name.
func submit(player_name: String, score: int, player_id: String = "") -> LasmaAnswer:
	var parameters: Dictionary = {"appId": app_id, "name": player_name, "score": score, "limit": 1}
	if not player_id.is_empty():
		parameters["playerId"] = player_id
	return await _send(HTTPClient.METHOD_POST, "", JSON.stringify(parameters))


func _send(method: HTTPClient.Method, query: String, body: String = "") -> LasmaAnswer:
	var is_reading: bool = method == HTTPClient.METHOD_GET
	var pause: int = (_reading_pauses_until if is_reading else _writing_pauses_until) - Time.get_ticks_msec()
	if pause > 0:
		return LasmaAnswer.from_problem(LasmaAnswer.Problem.TOO_MANY_REQUESTS, ceili(pause / 1000.0))
	var headers: PackedStringArray = []
	if not is_reading:
		headers.append("Content-Type: application/json")
		if not write_key.is_empty():
			headers.append("X-Api-Key: " + write_key)
	# One node can only do one thing at a time, so everything gets its own.
	var request: HTTPRequest = HTTPRequest.new()
	request.timeout = timeout
	request.body_size_limit = LARGEST_ANSWER
	# Leave `use_threads` off. A thread that waits for a silent server cannot be stopped: the whole game
	# would stand still at the timeout, or when the player quits.
	add_child(request)
	var answer: LasmaAnswer
	if request.request(url + query, headers, method, body) == OK:
		var response: Array = await request.request_completed
		answer = LasmaAnswer.from_response.callv(response)
	else:
		answer = LasmaAnswer.from_problem(LasmaAnswer.Problem.NO_CONNECTION)
	request.queue_free()
	if answer.problem == LasmaAnswer.Problem.TOO_MANY_REQUESTS:
		var end: int = Time.get_ticks_msec() + answer.retry_after * 1000
		if is_reading:
			_reading_pauses_until = end
		else:
			_writing_pauses_until = end
	return answer
