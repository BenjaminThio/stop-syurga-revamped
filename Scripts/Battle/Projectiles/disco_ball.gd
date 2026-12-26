class_name DiscoBall
extends HitBox
## Turns five beams step by step. Shooting the ball swaps white and blue beams.

## The scene has this many beams, too.
const BEAM_COUNT: int = 5
const STEP: float = TAU / BEAM_COUNT
const PAUSE: float = 0.3
const BLINK_TIME: float = 0.073

## Degrees per second.
@export var turn_speed: float = 200.0
## Beams can become orange as well.
@export var has_orange_beams: bool = false

var _beams: Array[HitBox] = []

@onready var _pivot: Node2D = $Beams
@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	_beams.assign(_pivot.get_children())
	shot.connect(_swap_colors)
	_turn()


func _turn() -> void:
	var from: float = _pivot.rotation
	var tween: Tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(_rotate_beams, from, from + STEP, STEP / deg_to_rad(turn_speed)).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(PAUSE)
	tween.tween_callback(_turn)


## A beam gets a new colour when it passes the top, where the ball hides the change.
func _rotate_beams(angle: float) -> void:
	for beam: HitBox in _beams:
		var before: float = wrapf(_pivot.rotation + beam.rotation - PI, -PI, PI)
		var after: float = wrapf(angle + beam.rotation - PI, -PI, PI)
		if before < 0.0 and after >= 0.0 and after - before < PI:
			beam.kind = randi_range(HitBox.Kind.WHITE, HitBox.Kind.ORANGE if has_orange_beams else HitBox.Kind.BLUE) as HitBox.Kind
	_pivot.rotation = angle


func _swap_colors() -> void:
	Audio.play(&"blink")
	for beam: HitBox in _beams:
		if beam.kind == HitBox.Kind.WHITE:
			beam.kind = HitBox.Kind.BLUE
		elif beam.kind == HitBox.Kind.BLUE:
			beam.kind = HitBox.Kind.WHITE
	_sprite.frame = 1
	var tween: Tween = create_tween()
	tween.tween_property(_sprite, ^"frame", 0, 0.0).set_delay(BLINK_TIME)
