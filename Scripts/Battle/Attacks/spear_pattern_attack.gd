class_name SpearPatternAttack
extends SpearAttack
## Spears in a fixed order, written as text.
##
## A pattern is a list of throws: colour, flight direction, speed and pause until the next throw.
## `R down 706 0.1` is a red spear flying down at 706 pixels per second, then a pause of 0.1 s.

const LAST_WAIT: float = 3.0
const TYPES: Dictionary[String, Type] = {"R": Type.RED, "Y": Type.YELLOW}
const FLIGHTS: Dictionary[String, Vector2] = {
	"up": Vector2.UP,
	"right": Vector2.RIGHT,
	"down": Vector2.DOWN,
	"left": Vector2.LEFT,
}

var _pattern: String


func _init(pattern: String) -> void:
	_pattern = pattern


## Four quick spears from one side and one slower spear from another, twice, everything repeated.
static func fast_volleys() -> String:
	const VOLLEYS: PackedStringArray = ["down right left", "left down up", "right up down", "up left right"]
	var pattern: String = ""
	for words: String in VOLLEYS:
		var volley: PackedStringArray = words.split(" ")
		var quick: String = "R %s 706 0.1\n" % volley[0]
		var first_half: String = quick.repeat(3) + "R %s 706 0.08\nR %s 538 0.3\n" % [volley[0], volley[1]]
		var second_half: String = quick.repeat(3) + "R %s 706 0.06\nR %s 538 0.5\n" % [volley[0], volley[2]]
		pattern += (first_half + second_half).repeat(2)
	for flight: String in ["down", "right", "left", "up"] as Array[String]:
		pattern += "Y %s 538 0.4\n" % flight
	return pattern + "R down 112 0.3"


static func all_around() -> String:
	var pattern: String = "R down 190 0.4\nR down 190 0.4\nR down 190 1.8\n"
	for flight: String in ["left", "up", "right", "down", "left", "up", "right", "down", "right", "up"] as Array[String]:
		pattern += "R %s 784 0.4\n" % flight
	pattern += "R left 784 0.7\n"
	const OPPOSITE: Dictionary[String, String] = {"left": "right", "right": "left", "up": "down", "down": "up"}
	for flight: String in ["left", "down", "right", "up", "right", "up", "left"] as Array[String]:
		pattern += "R %s 448 0.2\nY %s 437 0.65\n" % [flight, OPPOSITE[flight]]
	pattern += "R down 448 0.2\nY up 437 1.0\n"
	pattern += "R right 336 0.3\nR down 336 0.3\n".repeat(2) + "R right 336 0.3\nR down 336 0.5\n"
	return pattern + "Y left 370 0.3\nY up 370 0.3\n".repeat(3)


func _perform() -> void:
	for line: String in _pattern.split("\n", false):
		var words: PackedStringArray = line.split(" ", false)
		throw(TYPES[words[0]], FLIGHTS[words[1]], words[2].to_float())
		await wait(words[3].to_float())
	await wait(LAST_WAIT)
