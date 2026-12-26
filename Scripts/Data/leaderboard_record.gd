class_name LeaderboardRecord
extends Serializable
## What the game remembers about its line in the online ranking. It outlives a reset of the game:
## there is one line for each save file, and it always shows the best run.

## Given by the server for the first submission. With it the same line is changed later. Without it
## every submission would add another one.
var leaderboard_player_id: String = ""
## The most EXP this player has ever had, and the name they had then.
var highest_exp: int = 0
var player_name: String = ""
## What the server knows. Less than [member highest_exp] while a submission is still missing.
var submitted_exp: int = 0
## Place after the last submission. Others may have overtaken since then.
var last_rank: int = 0
## "name", "score" and "time" of a first submission without an answer, for example because the
## connection broke. The line may exist, but the game does not know its id.
var unanswered: Dictionary = {}


## A save file can be damaged, or somebody has edited it.
func from_dictionary(source: Dictionary) -> void:
	super(source)
	if not (unanswered.get("name") is String and unanswered.get("score") is int and unanswered.get("time") is int):
		unanswered = {}


func is_pending() -> bool:
	return highest_exp > submitted_exp


## Returns whether it is a new record.
func improve(experience: int, name_of_player: String) -> bool:
	if experience <= highest_exp:
		return false
	highest_exp = experience
	player_name = name_of_player
	return true


func confirm(entry: LeaderboardEntry, score: int) -> void:
	leaderboard_player_id = entry.id
	submitted_exp = score
	last_rank = entry.rank
	unanswered = {}
