class_name LeaderboardEntry
extends RefCounted
## One line of the ranking.

## Characters that are invisible, turn the direction of the text around, or begin a new line. A name comes from another
## player and must not be able to disturb the rest of the line.
const UNWANTED: String = "\u200b\u200e\u200f\u202a\u202b\u202c\u202d\u202e\u2066\u2067\u2068\u2069\ufeff\u061c\u0085\u2028\u2029"
const MONTHS: PackedStringArray = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

var id: String = ""
var name: String = ""
var score: int = 0
## Starts at 1.
var rank: int = 0
## Seconds since 1970, or 0 if the date cannot be read.
var time: int = 0


## Returns null when something important is missing, because the text comes from the internet.
static func parse(data: Variant) -> LeaderboardEntry:
	var fields: Dictionary = data if data is Dictionary else {}
	if not (fields.get("id") is String and fields.get("name") is String):
		return null
	if not (_is_number(fields.get("score")) and _is_number(fields.get("rank"))):
		return null
	var entry: LeaderboardEntry = LeaderboardEntry.new()
	entry.id = fields["id"]
	entry.name = clean_name(fields["name"] as String)
	# JSON knows only one kind of number, so Godot reads all of them as float: 100.0
	entry.score = type_convert(fields["score"], TYPE_INT)
	entry.rank = type_convert(fields["rank"], TYPE_INT)
	entry.time = parse_date(str(fields.get("datetime", "")))
	return entry


static func _is_number(value: Variant) -> bool:
	return value is float or value is int


static func clean_name(text: String) -> String:
	for character: String in UNWANTED:
		text = text.replace(character, "")
	# The second one also removes line breaks and other control characters.
	text = text.strip_edges().strip_escapes()
	return text if not text.is_empty() else "?"


## "Tue, 28 Oct 2025 07:00:12 GMT" -> 1761634812
static func parse_date(text: String) -> int:
	var parts: PackedStringArray = text.split(" ", false)
	if parts.size() < 5 or not MONTHS.has(parts[2]):
		return 0
	var iso: String = "%04d-%02d-%02dT%s" % [parts[3].to_int(), MONTHS.find(parts[2]) + 1, parts[1].to_int(), parts[4]]
	return Time.get_unix_time_from_datetime_string(iso)


## 1234567 -> "1,234,567"
static func format_number(number: int) -> String:
	var digits: String = str(absi(number))
	var result: String = ""
	for index: int in digits.length():
		if index > 0 and (digits.length() - index) % 3 == 0:
			result += ","
		result += digits[index]
	return "-" + result if number < 0 else result
