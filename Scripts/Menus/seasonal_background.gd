class_name SeasonalBackground
extends Node2D
## Snow, leaves or the sun behind the settings, depending on the current month.

enum Season { WINTER, SPRING, SUMMER, AUTUMN }

## One scene for each [enum Season].
@export var scenes: Array[PackedScene] = []
## One track for each [enum Season].
@export var tracks: Array[AudioStream] = []

var season: Season = current_season()


func _ready() -> void:
	add_child(scenes[season].instantiate())


func music() -> AudioStream:
	return tracks[season]


## December counts as month 0, so every season is a group of three months.
static func current_season() -> Season:
	var month: int = Time.get_date_dict_from_system()["month"]
	return floori(month % 12 / 3.0) as Season
