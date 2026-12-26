class_name Soul
extends CharacterBody2D
## The player's heart: the cursor in the battle menus and the one who dodges in the enemy's turn.

enum Form { DETERMINATION, INTEGRITY, KINDNESS, PERSEVERANCE, JUSTICE }

const COLORS: Dictionary[Form, Color] = {
	Form.DETERMINATION: Color.RED,
	Form.INTEGRITY: Color.BLUE,
	Form.KINDNESS: Color(0.004, 0.753, 0.0),
	Form.PERSEVERANCE: Color(0.847, 0.204, 0.851),
	Form.JUSTICE: Color.YELLOW,
}

const IMMUNITY_TIME: float = 0.6
const IMMUNITY_BLINKS: int = 2
const TURN_TIME: float = 0.3
const CURSOR_TIME: float = 0.07
const GHOST_TIME: float = 0.5
const SPLIT_DELAY: float = 0.2
const SHATTER_DELAY: float = 1.0
const SHARD_COUNT: int = 5
const SHARD: PackedScene = preload("res://Instances/Battle/shard.tscn")

## Set by the battle before the first turn.
var box: BattleBox
var health: Health
## Attack value of the current enemy. Hit boxes multiply it.
var enemy_attack: int = 0
var form: Form = Form.DETERMINATION
## The player can move and be hurt. Only true during the enemy's turn.
var is_in_control: bool = false:
	set(value):
		is_in_control = value
		velocity = Vector2.ZERO
		# Movement in physics ticks is smoothed. Menus move the heart by tween, which needs no help.
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON if value else Node.PHYSICS_INTERPOLATION_MODE_OFF
		_collision.set_deferred(&"disabled", not value)
		if not value:
			_form.exit()
## Toggled with the cheat keys.
var is_invincible: bool = false

var _form: SoulForm = DeterminationForm.new(self)
var _is_immune: bool = false
var _immunity_tween: Tween
var _turn_tween: Tween
var _cursor_tween: Tween

@onready var shield: Shield = $Shield
@onready var legs: AnimatedSprite2D = $Legs
@onready var _sprite: AnimatedSprite2D = $Sprite
@onready var _hurt_area: Area2D = $HurtArea
@onready var _collision: CollisionShape2D = $Collision


func _ready() -> void:
	legs.hide()
	_sprite.self_modulate = COLORS[form]


func _physics_process(delta: float) -> void:
	if not is_in_control:
		return
	_form.move(delta)
	_look_for_danger()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cheat"):
		is_invincible = not is_invincible
		show_ghost()
	elif is_in_control:
		_form.handle_input(event)


func color() -> Color:
	return COLORS[form]


## Moves without leaving a streak between the old and the new place.
func teleport(place: Vector2) -> void:
	if _cursor_tween != null:
		_cursor_tween.kill()
	position = place
	reset_physics_interpolation()


## Slides to a menu entry.
func point_at(place: Vector2) -> void:
	if not visible:
		teleport(place)
		show()
		return
	if _cursor_tween != null:
		_cursor_tween.kill()
	_cursor_tween = create_tween()
	_cursor_tween.tween_property(self, ^"position", place, CURSOR_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func change_form(new_form: Form) -> void:
	_form.exit()
	form = new_form
	_form = create_form(new_form)
	_sprite.self_modulate = color()
	if new_form != Form.JUSTICE:
		turn(0.0)
	_form.enter()
	show_ghost()


func create_form(new_form: Form) -> SoulForm:
	match new_form:
		Form.INTEGRITY:
			return IntegrityForm.new(self)
		Form.KINDNESS:
			return KindnessForm.new(self)
		Form.PERSEVERANCE:
			return PerseveranceForm.new(self)
		Form.JUSTICE:
			return JusticeForm.new(self)
	return DeterminationForm.new(self)


func turn(angle: float) -> void:
	if is_equal_approx(_sprite.rotation, angle):
		return
	if _turn_tween != null:
		_turn_tween.kill()
	_turn_tween = create_tween()
	_turn_tween.tween_property(_sprite, ^"rotation", angle, TURN_TIME)


## A copy of the heart that grows and fades.
func show_ghost() -> void:
	var ghost: Sprite2D = Sprite2D.new()
	ghost.texture = _sprite.sprite_frames.get_frame_texture(&"split", 0)
	ghost.rotation = _sprite.rotation
	ghost.self_modulate = color()
	add_child(ghost)
	var tween: Tween = ghost.create_tween().set_parallel()
	tween.tween_property(ghost, ^"scale", Vector2(2.0, 2.0), GHOST_TIME)
	tween.tween_property(ghost, ^"self_modulate:a", 0.0, GHOST_TIME)
	tween.chain().tween_callback(ghost.queue_free)


## The heart splits and shatters. Await it.
func shatter() -> void:
	_sprite.modulate.a = 1.0
	await Wait.seconds(self, SPLIT_DELAY)
	_sprite.frame = 1
	Audio.play(&"heart_split")
	await Wait.seconds(self, SHATTER_DELAY)
	for i: int in SHARD_COUNT:
		var shard: Shard = SHARD.instantiate()
		shard.self_modulate = color()
		add_child(shard)
	_sprite.hide()
	Audio.play(&"heart_shatter")
	await Wait.seconds(self, SHATTER_DELAY)


func _look_for_danger() -> void:
	var is_moving: bool = not velocity.is_zero_approx()
	for area: Area2D in _hurt_area.get_overlapping_areas():
		var hit_box: HitBox = area as HitBox
		if hit_box != null and hit_box.hurts and hit_box.can_hurt(is_moving):
			hit_box.hit.emit()
			_take_damage(enemy_attack * hit_box.damage_multiplier)
			return


func _take_damage(amount: int) -> void:
	if is_invincible or _is_immune:
		return
	health.damage(amount)
	if health.is_depleted():
		return
	Audio.play(&"hurt")
	BattleCamera.shake_current(self, 7.0, 0.2)
	_become_immune()


func _become_immune() -> void:
	_is_immune = true
	var fade_time: float = IMMUNITY_TIME / IMMUNITY_BLINKS / 2.0
	if _immunity_tween != null:
		_immunity_tween.kill()
	_immunity_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for i: int in IMMUNITY_BLINKS:
		_immunity_tween.tween_property(_sprite, ^"modulate:a", 0.3, fade_time)
		_immunity_tween.tween_property(_sprite, ^"modulate:a", 1.0, fade_time)
	_immunity_tween.tween_property(self, ^"_is_immune", false, 0.0)
