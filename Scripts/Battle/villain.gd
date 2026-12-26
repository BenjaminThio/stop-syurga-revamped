class_name Villain
extends Node2D
## Yi Fan: his picture, his numbers and his reactions. What happens next is up to the battle states.

const SPIN_SPEED: float = deg_to_rad(314.0)
const HURT_SCALE: Vector2 = Vector2(0.7, 0.7)
const NORMAL_SCALE: Vector2 = BattleLayout.VILLAIN_SCALE
const FADE_TIME: float = 0.5
const HEALTH_BAR_TIME: float = 0.7
const VAPORIZE_TIME: float = 1.4
const DAMAGE_NUMBER: PackedScene = preload("res://Instances/Battle/damage_number.tscn")

@export var max_health: int = 28900
@export var attack: int = 3
@export var defense: int = 0
@export var is_spareable: bool = false
@export var reward_exp: int = 100
@export var reward_gold: int = 100

var health: Health
var is_spinning: bool = false:
	set(value):
		is_spinning = value
		set_process(value)
		if not value:
			_sprite.rotation = 0.0
			_shield.rotation = 0.0

var _fade_tween: Tween

@onready var speech: SpeechBubble = $Speech
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _shield: VillainShield = $Shield
@onready var _shaker: Shaker = $Sprite/Shaker
@onready var _health_bar: ProgressBar = $HealthBar
@onready var _spare_particles: CPUParticles2D = $SpareParticles
@onready var _dust: CPUParticles2D = $Dust


func _ready() -> void:
	health = Health.new(max_health)
	_sprite.scale = NORMAL_SCALE
	_health_bar.max_value = max_health
	_health_bar.value = max_health
	_health_bar.hide()
	is_spinning = false


func _process(delta: float) -> void:
	_sprite.rotation = fmod(_sprite.rotation + SPIN_SPEED * delta, TAU)
	_shield.rotation = -_sprite.rotation * 0.5


func display_name() -> String:
	return Lang.text(&"VILLAIN_NAME").to_upper()


## Half transparent while his attack is running.
func fade_to(alpha: float) -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, ^"modulate:a", alpha, FADE_TIME)


## Shows the damage. [param is_harmless] leaves his health as it is.
func take_hit(amount: int, is_harmless: bool) -> void:
	is_spinning = false
	_sprite.frame = 1
	_sprite.scale = HURT_SCALE
	_health_bar.show()
	if not is_harmless:
		health.damage(amount)
		create_tween().tween_property(_health_bar, ^"value", health.current, HEALTH_BAR_TIME)
	_shaker.shake(20.0 if health.is_depleted() else 15.0, 1.2)
	Audio.play(&"hurtfen")
	Audio.play(&"damage")
	_show_number(str(amount), Color.RED)


func recover_from_hit() -> void:
	_sprite.frame = 0
	_sprite.scale = NORMAL_SCALE
	_health_bar.hide()


func show_miss() -> void:
	_show_number(Lang.text(&"FIGHT_MISS"), Color.WHITE)


func spare() -> void:
	is_spinning = false
	_sprite.self_modulate.a = 0.5
	_spare_particles.emitting = true
	Audio.play(&"vaporized")


## Turns into dust from top to bottom.
func vaporize() -> void:
	is_spinning = false
	Audio.play(&"vaporized")
	_dust.emitting = true
	var top: float = _dust.position.y
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_sprite.material, ^"shader_parameter/progress", 1.0, VAPORIZE_TIME).from(0.0)
	tween.tween_property(_dust, ^"position:y", -top, VAPORIZE_TIME)
	tween.chain().tween_property(_dust, ^"emitting", false, 0.0)
	tween.chain().tween_callback(_sprite.hide)


func _show_number(content: String, color: Color) -> void:
	var number: DamageNumber = DAMAGE_NUMBER.instantiate()
	add_child(number)
	number.pop_up(content, color)
	var tween: Tween = number.create_tween()
	tween.tween_interval(FightState.HIT_PAUSE)
	tween.tween_callback(number.queue_free)
