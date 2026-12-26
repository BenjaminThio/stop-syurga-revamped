class_name IntroTimeline
extends RefCounted
## Knows what the intro looks like at any moment.
##
## Everything is calculated once from the length of the music and of the texts. Afterwards the
## intro only asks "what is visible at second 42?", so a slow frame cannot delay what comes next.

const PICTURE_FADE_IN: float = 0.5
## Longer than the pause between two lines, so the next picture appears while this one still fades.
const PICTURE_FADE_OUT: float = 1.0
## How long a finished line stays with its picture, and then without it.
const READING_TIME: float = 1.5
const TEXT_ONLY_TIME: float = 0.5
## The music keeps playing for this long after everything else has been divided up.
const MUSIC_TAIL: float = 10.0
## The last picture has an animation of its own and stays for a fixed time.
const LAST_PICTURE_TIME: float = 14.0
const DARKNESS_AT_THE_END: float = 2.0

var lines: PackedStringArray
## The second at which the intro is over.
var end: float

var _seconds_per_character: float
var _starts: PackedFloat32Array = []


func _init(new_lines: PackedStringArray, music_length: float) -> void:
	lines = new_lines
	var pauses: float = (READING_TIME + TEXT_ONLY_TIME) * lines.size()
	_seconds_per_character = (music_length - MUSIC_TAIL - pauses) / "".join(lines).length()
	var next_start: float = 0.0
	for line: String in lines:
		_starts.append(next_start)
		next_start += line.length() * _seconds_per_character + READING_TIME + TEXT_ONLY_TIME
	end = _starts[-1] + LAST_PICTURE_TIME + DARKNESS_AT_THE_END


## The line that is being told at [param time].
func line_at(time: float) -> int:
	return maxi(_starts.bsearch(time, false) - 1, 0)


func seconds_since_start(line: int, time: float) -> float:
	return time - _starts[line]


## Drops to 0 again when the line has been readable for long enough.
func visible_characters(line: int, time: float) -> int:
	var elapsed: float = seconds_since_start(line, time)
	if elapsed >= _typing_time(line) + READING_TIME + TEXT_ONLY_TIME:
		return 0
	return clampi(floori(elapsed / _seconds_per_character) + 1, 0, lines[line].length())


func picture_opacity(line: int, time: float) -> float:
	var elapsed: float = seconds_since_start(line, time)
	var is_last: bool = line == lines.size() - 1
	var fade_out_start: float = LAST_PICTURE_TIME if is_last else _typing_time(line) + READING_TIME
	var fade_out_time: float = PICTURE_FADE_IN if is_last else PICTURE_FADE_OUT
	var fade_in: float = clampf(elapsed / PICTURE_FADE_IN, 0.0, 1.0)
	var fade_out: float = clampf((elapsed - fade_out_start) / fade_out_time, 0.0, 1.0)
	return fade_in * (1.0 - fade_out)


func _typing_time(line: int) -> float:
	return lines[line].length() * _seconds_per_character
