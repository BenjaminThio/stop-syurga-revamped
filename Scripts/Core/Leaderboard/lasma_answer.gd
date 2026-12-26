class_name LasmaAnswer
extends RefCounted
## What came back from LASMA, or why nothing did.

enum Problem {
	NONE,
	## Offline, or the server cannot be reached.
	NO_CONNECTION,
	## 401: the write key is missing or wrong.
	WRONG_KEY,
	## 403: the app is set to "Disabled" in the console.
	CLOSED,
	## 404: there is no such app or player.
	NOT_FOUND,
	## 429: ask again after [member retry_after] seconds.
	TOO_MANY_REQUESTS,
	## 500, or an answer that makes no sense.
	SERVER_ERROR,
}

const LONGEST_WAIT: int = 3600

var problem: Problem = Problem.NONE
var retry_after: int = 0
## The game cannot know whether the server has done what it was asked to.
var is_uncertain: bool = false

## What the clock of the server says, in seconds since 1970. 0 in a browser, which does not tell.
var server_time: int = 0

var entries: Array[LeaderboardEntry] = []
## Leads to the next page. Empty on the last one.
var next_cursor: String = ""
## Only after a submission: the line of this player.
var own: LeaderboardEntry


static func from_problem(new_problem: Problem, seconds: int = 0) -> LasmaAnswer:
	var answer: LasmaAnswer = LasmaAnswer.new()
	answer.problem = new_problem
	answer.retry_after = seconds
	return answer


## The parameters are those of [signal HTTPRequest.request_completed].
static func from_response(result: int, status: int, headers: PackedStringArray, body: PackedByteArray) -> LasmaAnswer:
	var answer: LasmaAnswer = LasmaAnswer.new()
	if result != HTTPRequest.RESULT_SUCCESS:
		answer.problem = Problem.NO_CONNECTION
		answer.is_uncertain = not result in [HTTPRequest.RESULT_CANT_RESOLVE, HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR]
		return answer
	answer.server_time = LeaderboardEntry.parse_date(_header(headers, "Date"))
	match status:
		200, 201:
			answer.next_cursor = _header(headers, "X-Next-Cursor")
			if not answer._read(body):
				answer.problem = Problem.SERVER_ERROR
				answer.is_uncertain = true
		401:
			answer.problem = Problem.WRONG_KEY
		403:
			answer.problem = Problem.CLOSED
		404, 410:
			answer.problem = Problem.NOT_FOUND
		429:
			answer.problem = Problem.TOO_MANY_REQUESTS
			answer.retry_after = clampi(_header(headers, "Retry-After").to_int(), 1, LONGEST_WAIT)
		_:
			answer.problem = Problem.SERVER_ERROR
			answer.is_uncertain = status >= 500
	return answer


func is_ok() -> bool:
	return problem == Problem.NONE


## A page is a list of players. The answer to a submission has the player in "success".
func _read(body: PackedByteArray) -> bool:
	# Unlike `JSON.parse_string()` this one reports no error when a hotel network answers with its
	# own web page.
	var json: JSON = JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		return false
	if json.data is Array:
		for line: Variant in json.data as Array:
			var entry: LeaderboardEntry = LeaderboardEntry.parse(line)
			if entry != null:
				entries.append(entry)
		return true
	if json.data is Dictionary:
		own = LeaderboardEntry.parse((json.data as Dictionary).get("success"))
	return own != null


## Browsers write the names of headers in small letters.
static func _header(headers: PackedStringArray, title: String) -> String:
	for header: String in headers:
		if header.get_slice(":", 0).strip_edges().nocasecmp_to(title) == 0:
			return header.substr(header.find(":") + 1).strip_edges()
	return ""
