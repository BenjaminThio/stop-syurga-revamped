class_name Battle
extends Node2D
## Root of the battle scene. Owns everything the battle states work with, and nothing else:
## what happens when is decided in `Scripts/Battle/States`.

const OPENING: StringName = &"Opening"
const ACTION_SELECT: StringName = &"ActionSelect"
const TARGET_SELECT: StringName = &"TargetSelect"
const ACT_MENU: StringName = &"ActMenu"
const ITEM_MENU: StringName = &"ItemMenu"
const MERCY_MENU: StringName = &"MercyMenu"
const FIGHT: StringName = &"Fight"
const EVENTS: StringName = &"Events"
const ENEMY_TURN: StringName = &"EnemyTurn"
const VICTORY: StringName = &"Victory"
const SPARED: StringName = &"Spared"
const FLED: StringName = &"Fled"
const GAME_OVER: StringName = &"GameOver"
const LEAVE: StringName = &"Leave"

const MUSIC: AudioStream = preload("res://Musics/mus_stop_syurga.ogg")
const FLASH_TIME: float = 0.3

var items: Array[Item] = Item.starting_items()
## Index into the [AttackCatalog].
var next_attack: int = 0

@onready var camera: BattleCamera = $Camera
@onready var villain: Villain = $Villain
@onready var box: BattleBox = $Box
@onready var narrator: Narrator = $Narrator
@onready var target_line: TargetLine = $TargetLine
@onready var option_panel: OptionPanel = $OptionPanel
@onready var stats: StatsBar = $Stats
@onready var actions: ActionBar = $Actions
@onready var soul: Soul = $Soul
## Parent of the attacks.
@onready var arena: Node2D = $Arena
@onready var game_over: GameOver = $GameOver
@onready var music_picker: MusicPicker = $MusicPicker
@onready var _flash: ColorRect = $Flash
@onready var _states: StateMachine = $States


func _ready() -> void:
	soul.box = box
	soul.health = Health.new(Save.profile.max_health())
	soul.health.depleted.connect(_on_soul_died)
	actions.soul = soul
	stats.track(soul.health)
	_flash.hide()
	_add_states()
	if Session.is_story_mode():
		_states.go(OPENING)
	else:
		next_attack = Session.single_attack
		actions.remove(ActionBar.Action.ACT)
		villain.is_spinning = true
		play_music()
		_states.go(ACTION_SELECT)


## Shows texts, lets the villain speak and so on, then continues with another state.
func play(sequence: EventSequence) -> void:
	_states.go(EVENTS, sequence)


func play_music() -> void:
	Audio.play_music(MUSIC)


## In endless practice the villain cannot be defeated.
func is_endless() -> bool:
	return not Session.is_story_mode() and Save.settings.endless


## The story goes through all attacks. Practice repeats the chosen one.
func advance_attack() -> void:
	if Session.is_story_mode():
		next_attack = (next_attack + 1) % AttackCatalog.count()


func flash(color: Color) -> void:
	_flash.color = color
	_flash.show()
	var tween: Tween = create_tween()
	tween.tween_property(_flash, ^"color:a", 0.0, FLASH_TIME).from(0.8)
	tween.tween_callback(_flash.hide)


func hide_everything_but_soul() -> void:
	for item: CanvasItem in [villain, box, narrator, target_line, option_panel, stats, actions, arena] as Array[CanvasItem]:
		item.hide()
	# Bullets of the yellow soul would still fly, and hit the hidden villain.
	for child: Node in get_children():
		if child is Bullet:
			child.queue_free()


func _on_soul_died() -> void:
	# The hit is reported in the middle of a physics tick, where nodes must not be removed.
	_states.go.call_deferred(GAME_OVER)


func _add_states() -> void:
	_states.add(OPENING, OpeningState.new(self))
	_states.add(ACTION_SELECT, ActionSelectState.new(self))
	_states.add(TARGET_SELECT, TargetSelectState.new(self))
	_states.add(ACT_MENU, ActMenuState.new(self))
	_states.add(ITEM_MENU, ItemMenuState.new(self))
	_states.add(MERCY_MENU, MercyMenuState.new(self))
	_states.add(FIGHT, FightState.new(self))
	_states.add(EVENTS, EventsState.new(self))
	_states.add(ENEMY_TURN, EnemyTurnState.new(self))
	_states.add(VICTORY, VictoryState.new(self))
	_states.add(SPARED, SparedState.new(self))
	_states.add(FLED, FledState.new(self))
	_states.add(GAME_OVER, GameOverState.new(self))
	_states.add(LEAVE, LeaveState.new(self))
