class_name Encounter
extends Node2D
## The walk through the dark corridor to the villain, and after the battle the walk to the exit.
##
## This script only builds the scene and owns the parts. What happens when is decided by the states:
## [br]Walk -> Voice -> Walk -> ... -> Warning -> Walk -> Meeting -> Monologue -> Fall
## [br]Walk -> Leave (after the battle)

const MUSIC: AudioStream = preload("res://Musics/mus_void.ogg")

@onready var background: Sprite2D = $Background
@onready var corridor: Corridor = $Corridor
@onready var snack_table: SnackTable = $SnackTable
@onready var hud: WalkHud = $WalkHud
@onready var dialogue_box: DialogueBox = $DialogueBox
@onready var battle_fall: BattleFall = $BattleFall
@onready var _machine: StateMachine = $StateMachine


func _ready() -> void:
	Audio.play_music(MUSIC)
	if Session.is_walking_to_exit:
		corridor.show_exit()
	else:
		# The battle is the largest scene of the game. It loads while the player walks and reads.
		Scenes.prepare(Scenes.BATTLE)
		corridor.light.switched.connect(hud.hide_hint)
	hud.show_hint(not Session.is_walking_to_exit)
	_machine.add(&"Walk", EncounterWalk.new(self))
	_machine.add(&"Voice", EncounterVoice.new(self))
	_machine.add(&"Warning", EncounterWarning.new(self))
	_machine.add(&"Meeting", EncounterMeeting.new(self))
	_machine.add(&"Monologue", EncounterMonologue.new(self))
	_machine.add(&"Fall", EncounterFall.new(self))
	_machine.add(&"Leave", EncounterLeave.new(self))
	_machine.go(&"Walk")
