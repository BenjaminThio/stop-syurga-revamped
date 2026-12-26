extends Node
## Autoload `Scenes`. Changes scenes behind a transition, and loads them on a background thread.

enum Style { FADE, CURTAIN, DIAMONDS, HEART }

const INTRO: String = "res://Scenes/intro.tscn"
const LOGO: String = "res://Scenes/logo.tscn"
const NEW_GAME: String = "res://Scenes/new_game.tscn"
const MAIN_MENU: String = "res://Scenes/main_menu.tscn"
const SETTINGS: String = "res://Scenes/settings.tscn"
const ENCOUNTER: String = "res://Scenes/encounter.tscn"
const BATTLE: String = "res://Scenes/battle.tscn"
const SINGLE_ATTACK: String = "res://Scenes/single_attack.tscn"
const CREDITS: String = "res://Scenes/credits.tscn"
const EASTER_EGG: String = "res://Scenes/easter_egg.tscn"

const TRANSITION_SHADER: Shader = preload("res://Shaders/transition.gdshader")
## Frames drawn behind the cover before it opens. Shaders compile and textures upload when they are
## drawn for the first time, so those hitches happen while nobody can see them.
const WARM_UP_FRAMES: int = 3
## On the first visit the 3D shaders of these scenes are compiled, which can take seconds on a phone.
const SLOW_SCENES: PackedStringArray = [EASTER_EGG]
## Any other scene shows the heart when it needs more than this many seconds.
const PATIENCE: float = 0.4

## True from the start of a transition until the new scene is visible.
var is_changing: bool = false

var _cover: ColorRect
var _heart: LoadingHeart = LoadingHeart.new()
var _material: ShaderMaterial = ShaderMaterial.new()
## Resources are only cached while something holds a reference to them. Keeping the scenes makes
## every later visit instant.
var _loaded: Dictionary[String, PackedScene] = {}
var _tween: Tween
## False in the browser version, which has no threads. A "background" load then blocks until it is done.
var _can_load_in_background: bool = OS.has_feature("threads")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Physics interpolation smooths nodes that move in physics ticks and would only confuse menus
	# and tweens. So it is off everywhere, and the arena and the soul of the battle turn it on.
	get_tree().root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_cover = ColorRect.new()
	_material.shader = TRANSITION_SHADER
	_cover.material = _material
	layer.add_child(_cover)
	_cover.hide()
	_heart.position = ScreenFit.GAME_SIZE / 2.0
	layer.add_child(_heart)
	_heart.hide()
	Touch.screen_fit.changed.connect(_fit_cover)
	_fit_cover()


## Autoloads receive `_input` after the scene but before any `_unhandled_input`, which is where all
## scenes listen. Nobody can press a button twice while the screen is closing.
func _input(event: InputEvent) -> void:
	# A finger may be lifted meanwhile, which `Touch` has to know.
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		return
	if is_changing and not event.is_action_released(&"quit"):
		get_viewport().set_input_as_handled()


## Closes the screen, switches to [param path], and opens the screen again. A slow closing, such as
## a long fade to white, can be followed by a faster [param open_duration].
func change(path: String, style: Style = Style.FADE, duration: float = 0.5, color: Color = Color.BLACK, open_duration: float = duration) -> void:
	if is_changing:
		return
	is_changing = true
	if _can_load_in_background:
		prepare(path)
	await cover(style, duration, color)
	_heart.visible = SLOW_SCENES.has(path) and not _loaded.has(path)
	if _heart.visible or not _can_load_in_background:
		# Loading freezes the picture, so it has to wait until the closed screen has really been drawn.
		for i: int in 2:
			await get_tree().process_frame
		prepare(path)
	var scene: PackedScene = await _finish_loading(path)
	if scene == null:
		# The engine has reported what is wrong. Better the old scene than a black screen for ever.
		_loaded.erase(path)
		is_changing = false
		await uncover(open_duration)
		return
	# Never carry a paused tree into the next scene.
	get_tree().paused = false
	get_tree().change_scene_to_packed(scene)
	await get_tree().scene_changed
	await _settle()
	is_changing = false
	await uncover(open_duration)


## Exchanges the scenes without closing the screen. For a scene that begins with exactly the picture
## the old one ends with.
func cut(path: String) -> void:
	if is_changing:
		return
	is_changing = true
	prepare(path)
	var scene: PackedScene = await _finish_loading(path)
	_heart.hide()
	if scene == null:
		_loaded.erase(path)
	else:
		await get_tree().process_frame
		_replace_scene(scene.instantiate())
		await _settle()
	is_changing = false


## Starts loading a scene in the background, for example while the player reads a dialogue.
## The browser version stands still meanwhile, so call this when nothing moves: in `_ready()` of a
## scene the screen is still closed.
func prepare(path: String) -> void:
	if not _loaded.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path)


## Covers the screen without changing the scene.
func cover(style: Style = Style.FADE, duration: float = 0.5, color: Color = Color.BLACK) -> void:
	_material.set_shader_parameter(&"style", style)
	_material.set_shader_parameter(&"cover_color", color)
	await _animate(1.0, duration)


func uncover(duration: float = 0.5) -> void:
	_heart.hide()
	await _animate(0.0, duration)
	_cover.hide()


## The point a [constant Style.HEART] transition closes on.
func set_focus(screen_position: Vector2) -> void:
	_material.set_shader_parameter(&"focus", screen_position - _cover.position)


## On a phone the screen is larger than the picture.
func _fit_cover() -> void:
	_cover.position = Touch.area.position
	_cover.size = Touch.area.size
	_material.set_shader_parameter(&"screen_size", _cover.size)
	set_focus(Touch.area.get_center())


func _animate(target: float, duration: float) -> void:
	if _tween != null:
		_tween.kill()
	# The player may leave again while the screen is still opening. It closes from there.
	var from: float = _material.get_shader_parameter(&"progress") if _cover.visible else 1.0 - target
	_material.set_shader_parameter(&"progress", from)
	_cover.show()
	_tween = create_tween()
	_tween.tween_property(_material, ^"shader_parameter/progress", target, duration).from(from) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween.finished


## `change_scene_to_packed()` leaves one frame without any scene, which is seen as a black flicker.
func _replace_scene(new_scene: Node) -> void:
	var tree: SceneTree = get_tree()
	var old_scene: Node = tree.current_scene
	tree.root.remove_child(old_scene)
	old_scene.queue_free()
	tree.root.add_child(new_scene)
	tree.current_scene = new_scene
	tree.scene_changed.emit()


func _settle() -> void:
	# A browser tab is closed without a warning. This keeps at least the play time until now.
	Save.write()
	for i: int in WARM_UP_FRAMES:
		await get_tree().process_frame


func _finish_loading(path: String) -> PackedScene:
	if not _loaded.has(path):
		var waited: float = 0.0
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
			waited += get_process_delta_time()
			if waited > PATIENCE:
				_heart.show()
		_loaded[path] = ResourceLoader.load_threaded_get(path)
	return _loaded[path]
