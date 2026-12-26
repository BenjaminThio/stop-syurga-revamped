class_name DiscoAttack
extends BattleAttack

const BALL: PackedScene = preload("res://Instances/Projectiles/disco_ball.tscn")
const BALL_POSITION: Vector2 = Vector2(112.0, 32.0)
const SOUL_OFFSET: Vector2 = Vector2(0.0, 50.0)
const DURATION: float = 20.0

var _turn_speed: float
var _has_orange_beams: bool


func _init(turn_speed: float, has_orange_beams: bool) -> void:
	_turn_speed = turn_speed
	_has_orange_beams = has_orange_beams


func _perform() -> void:
	soul.teleport(soul.position + SOUL_OFFSET)
	var ball: DiscoBall = BALL.instantiate()
	ball.position = BALL_POSITION
	ball.turn_speed = _turn_speed
	ball.has_orange_beams = _has_orange_beams
	boxed.add_child(ball)
	await wait(DURATION)
