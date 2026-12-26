class_name PlayerProfile
extends Serializable
## Everything that is remembered about the player between sessions.

const MIN_NAME_LENGTH: int = 1
const MAX_NAME_LENGTH: int = 8

## Experience needed to leave each level: level 1 ends at 10, level 2 at 30, and so on.
const EXP_THRESHOLDS: PackedInt32Array = [
	0, 10, 30, 70, 120, 200, 300, 500, 800, 1200,
	1700, 2500, 3500, 5000, 7000, 10000, 15000, 25000, 50000, 99999,
]
const MAX_LEVEL: int = 20
## The story begins at level 16.
const STARTING_EXPERIENCE: int = 10000
const BASE_HEALTH: int = 16
const HEALTH_PER_LEVEL: int = 4
const MAX_LEVEL_HEALTH: int = 99

var name: String = ""
var experience: int = STARTING_EXPERIENCE
var gold: int = 0
var playtime: float = 0.0
## Shown in the main menu. There is only one place so far.
var location: int = 1
var seen_credits: bool = false
var deaths: int = 0
var victories: int = 0
var perfect_hits: int = 0


func has_started() -> bool:
	return not name.is_empty()


func level() -> int:
	for index: int in EXP_THRESHOLDS.size():
		if experience < EXP_THRESHOLDS[index]:
			return index
	return MAX_LEVEL


func max_health() -> int:
	var current_level: int = level()
	return MAX_LEVEL_HEALTH if current_level >= MAX_LEVEL else BASE_HEALTH + HEALTH_PER_LEVEL * current_level


## Adds a battle reward and returns whether it was enough to reach a new level.
func gain(reward_exp: int, reward_gold: int) -> bool:
	var previous_level: int = level()
	experience += reward_exp
	gold += reward_gold
	return level() > previous_level
