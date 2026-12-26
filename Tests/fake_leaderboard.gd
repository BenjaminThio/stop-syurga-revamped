class_name FakeLeaderboard
extends Node
## A tiny web server that answers like LASMA, so that no test ever touches the real ranking.

const APP_ID: String = "test-app"
const KEY: String = "lsk_test"
const STATUS_TEXTS: Dictionary[int, String] = {
	200: "OK", 201: "Created", 400: "Bad Request", 401: "Unauthorized", 403: "Forbidden",
	404: "Not Found", 429: "Too Many Requests", 500: "Internal Server Error",
}

## "id", "name", "score" and "time" of each player.
var players: Array[Dictionary] = []
## "method", "parameters" and "key" of everything that was asked.
var requests: Array[Dictionary] = []
## Answers with this error instead of doing anything.
var forced_status: int = 0
## Sent as it is instead of a real answer.
var forced_body: String = ""
## Does what it is asked to, but the answer gets lost.
var loses_answers: bool = false
## Accepts everything and never says a word.
var is_silent: bool = false
## The clock of the server is this many seconds ahead.
var clock_offset: int = 0
## Seconds before an answer.
var delay: float = 0.0

var _server: TCPServer = TCPServer.new()
var _open: Dictionary[StreamPeerTCP, PackedByteArray] = {}
var _next_id: int = 1
## Without a variable the connection would be closed.
var _forgotten: Array[StreamPeerTCP] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	assert(_server.listen(0, "127.0.0.1") == OK)
	use()


## Sends the game here instead of to the real server.
func use() -> void:
	Leaderboard.client.url = "http://127.0.0.1:%d/api/leaderboard" % _server.get_local_port()
	Leaderboard.client.app_id = APP_ID
	Leaderboard.client.write_key = KEY


func add_player(player_name: String, score: int) -> String:
	var id: String = "player-%d" % _next_id
	_next_id += 1
	players.append({"id": id, "name": player_name, "score": score, "time": _now()})
	return id


func _now() -> int:
	return roundi(Time.get_unix_time_from_system()) + clock_offset


func count(method: String) -> int:
	return requests.filter(func(request: Dictionary) -> bool: return request["method"] == method).size()


func _process(_delta: float) -> void:
	while _server.is_connection_available():
		_open[_server.take_connection()] = PackedByteArray()
	for peer: StreamPeerTCP in _open.keys():
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_open.erase(peer)
			continue
		if peer.get_available_bytes() > 0:
			var chunk: Array = peer.get_partial_data(peer.get_available_bytes())
			_open[peer] += chunk[1] as PackedByteArray
		var text: String = _open[peer].get_string_from_utf8()
		var head_end: int = text.find("\r\n\r\n")
		if head_end < 0:
			continue
		var head: PackedStringArray = text.substr(0, head_end).split("\r\n")
		var body: String = text.substr(head_end + 4)
		if body.to_utf8_buffer().size() < _header(head, "content-length").to_int():
			continue
		_open.erase(peer)
		_answer(peer, head, body)


func _answer(peer: StreamPeerTCP, head: PackedStringArray, body: String) -> void:
	var parameters: Dictionary = {}
	var address: String = head[0].get_slice(" ", 1)
	for pair: String in address.get_slice("?", 1).split("&") if address.contains("?") else PackedStringArray():
		parameters[pair.get_slice("=", 0)] = pair.get_slice("=", 1).uri_decode()
	if not body.is_empty():
		parameters.merge(JSON.parse_string(body) as Dictionary, true)
	var method: String = head[0].get_slice(" ", 0)
	requests.append({"method": method, "parameters": parameters, "key": _header(head, "x-api-key")})
	if is_silent:
		_forgotten.append(peer)
		return
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var headers: PackedStringArray = ["Content-Type: application/json", "Connection: close", "Date: " + _date(_now())]
	var status: int = 200
	var data: Variant
	if forced_status != 0:
		status = forced_status
		data = {"error": "Forced", "code": "forced"}
		if status == 429:
			headers.append("Retry-After: 2")
	elif parameters.get("appId") != APP_ID:
		status = 404
		data = {"error": "App not found.", "code": "not_found"}
	elif method == "GET":
		data = _page(parameters, headers)
	elif _header(head, "x-api-key") != KEY:
		status = 401
		data = {"error": "The write key is not valid for this app.", "code": "unauthorized"}
	else:
		var id: String = parameters.get("playerId", "")
		if id.is_empty():
			status = 201
			id = add_player(parameters["name"] as String, roundi(parameters["score"] as float))
		var index: int = players.find_custom(func(player: Dictionary) -> bool: return player["id"] == id)
		if index < 0:
			status = 404
			data = {"error": "Player not found.", "code": "not_found"}
		else:
			players[index].merge({"name": parameters["name"], "score": roundi(parameters["score"] as float)}, true)
			data = {"success": _sorted().filter(func(line: Dictionary) -> bool: return line["id"] == id)[0], "leaderboard": _sorted().slice(0, 1)}
	if not loses_answers:
		var bytes: PackedByteArray = (forced_body if not forced_body.is_empty() else JSON.stringify(data)).to_utf8_buffer()
		headers.append("Content-Length: %d" % bytes.size())
		peer.put_data(("HTTP/1.1 %d %s\r\n%s\r\n\r\n" % [status, STATUS_TEXTS[status], "\r\n".join(headers)]).to_utf8_buffer() + bytes)
	peer.disconnect_from_host()


func _page(parameters: Dictionary, headers: PackedStringArray) -> Array[Dictionary]:
	var lines: Array[Dictionary] = _sorted()
	var limit: int = (parameters.get("limit", "50") as String).to_int()
	var cursor: String = parameters.get("cursor", "")
	var start: int = 0 if cursor.is_empty() else cursor.trim_prefix("after/").trim_suffix("==").to_int()
	# The real ones also contain characters that must be escaped in an address.
	headers.append("X-Next-Cursor: " + ("after/%d==" % (start + limit) if start + limit < lines.size() else ""))
	return lines.slice(start, start + limit)


func _sorted() -> Array[Dictionary]:
	var lines: Array[Dictionary] = players.duplicate(true)
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
	for index: int in lines.size():
		lines[index]["rank"] = index + 1
		lines[index]["datetime"] = _date(lines[index]["time"] as int)
	return lines


func _date(seconds: int) -> String:
	var date: Dictionary = Time.get_datetime_dict_from_unix_time(seconds)
	return "Tue, %02d %s %d %02d:%02d:%02d GMT" % [date["day"], LeaderboardEntry.MONTHS[date["month"] - 1], date["year"],
			date["hour"], date["minute"], date["second"]]


func _header(head: PackedStringArray, title: String) -> String:
	for line: String in head:
		if line.to_lower().begins_with(title + ":"):
			return line.substr(title.length() + 1).strip_edges()
	return ""
