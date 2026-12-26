extends Node3D
## The Yi Fan museum.

@export var music: AudioStream

@onready var _statue: Sprite3D = $Statue
@onready var _crosshair: Sprite2D = $Crosshair
@onready var _camera: Camera3D = $Player/Head/Camera3D


func _ready() -> void:
	Touch.screen_fit.changed.connect(_fit_screen)
	_fit_screen()
	Audio.play_music(music)


## A phone is wider or higher than the picture of the game.
func _fit_screen() -> void:
	_crosshair.position = Touch.area.get_center()
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if Touch.area.size.y > Touch.area.size.x else Camera3D.KEEP_HEIGHT


## The statue always faces the visitor.
func _process(_delta: float) -> void:
	var to_camera: Vector3 = _camera.global_position - _statue.global_position
	_statue.global_rotation = Vector3(0.0, atan2(-to_camera.x, -to_camera.z), 0.0)


func _on_teleporter_body_entered(body: Node3D) -> void:
	# The walls behind the door are bodies, too.
	if body is not MuseumVisitor:
		return
	Audio.stop_music(0.5)
	Scenes.change(Scenes.MAIN_MENU)
