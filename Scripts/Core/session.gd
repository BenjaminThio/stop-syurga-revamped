extends Node
## Autoload `Session`. What the current run needs to remember from one scene to the next.
## Nothing in here is saved.

## The value of [member single_attack] outside of the practice mode.
const STORY_MODE: int = -1

## Index into [AttackCatalog], or [constant STORY_MODE].
var single_attack: int = STORY_MODE
## Set once the encounter has been played: "Continue" then goes straight to the battle.
var has_met_villain: bool = false
## Set after defeating the villain: the encounter scene then plays the walk to the exit.
var is_walking_to_exit: bool = false
## Where the settings menu returns to.
var return_scene: String = Scenes.MAIN_MENU
## Set by "Reset": the new game scene skips the instructions and asks for a name.
var is_resetting: bool = false


func is_story_mode() -> bool:
	return single_attack == STORY_MODE
