class_name ShaderWarmUp
extends Node2D
## Draws every shader and particle effect of the game once, behind something opaque.
##
## The graphics driver compiles a shader when it is drawn for the first time, and the game stands
## still until that is done. During a fight this is a visible freeze. Here nobody notices it.
##
## The objects have to be really drawn: on the screen, visible and not fully transparent.

const SHADERS: Array[Shader] = [
	preload("res://Shaders/transition.gdshader"),
	preload("res://Shaders/dissolve.gdshader"),
	preload("res://Shaders/blur.gdshader"),
]
const EFFECTS: Array[PackedScene] = [
	preload("res://Instances/Effects/burst.tscn"),
]
## The first frames after loading are not always presented, so one would not be enough.
const FRAMES: int = 6

var _picture: Texture2D = preload("res://Sprites/dust.png")


## Await it. Frees itself afterwards.
func run() -> void:
	position = ScreenFit.GAME_SIZE / 2.0
	for shader: Shader in SHADERS:
		var sprite: Sprite2D = Sprite2D.new()
		var shader_material: ShaderMaterial = ShaderMaterial.new()
		shader_material.shader = shader
		sprite.material = shader_material
		sprite.texture = _picture
		add_child(sprite)
	for scene: PackedScene in EFFECTS:
		add_child(scene.instantiate())
	for i: int in FRAMES:
		await get_tree().process_frame
	queue_free()
