class_name WebTabGuard
extends Node
## Keeps sound and game together when the player switches to another browser tab.
##
## A hidden tab stops calling `requestAnimationFrame`, so `_process` stops, but the Web Audio clock
## keeps running and the music plays on. Suspending the AudioContext freezes music, sound effects
## and playback position at once, and resuming it continues all of them from the same spot.

var _document: JavaScriptObject
## A JavaScript callback is freed, and silently stops working, unless a reference is kept.
var _callback: JavaScriptObject
var _default_physics_steps: int = Engine.max_physics_steps_per_frame


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_callback = JavaScriptBridge.create_callback(_on_visibility_changed)
	_document = JavaScriptBridge.get_interface("document")
	# JavaScript members are looked up while the game runs, so Godot cannot check them in advance.
	@warning_ignore("unsafe_method_access")
	_document.addEventListener("visibilitychange", _callback)


func _on_visibility_changed(_arguments: Array) -> void:
	@warning_ignore("unsafe_property_access")
	var is_hidden: bool = _document.hidden
	if is_hidden:
		_set_audio_running(false)
		# The first frame after coming back would otherwise simulate up to 8 physics ticks at once.
		Engine.max_physics_steps_per_frame = 1
	else:
		_set_audio_running(true)
		_restore_physics_steps()


func _restore_physics_steps() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	Engine.max_physics_steps_per_frame = _default_physics_steps


func _set_audio_running(is_running: bool) -> void:
	# `GodotAudio` only exists inside the engine's own JavaScript, hence eval() instead of get_interface().
	JavaScriptBridge.eval("typeof GodotAudio !== 'undefined' && GodotAudio.ctx && GodotAudio.ctx.%s();" % ("resume" if is_running else "suspend"))
