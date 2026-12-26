class_name AnimatedAttack
extends BattleAttack
## Plays an attack that was drawn in the editor with an AnimationPlayer.

var _scene: PackedScene
var _is_boxed: bool
var _is_rewound: bool


func _init(scene: PackedScene, is_boxed: bool, is_rewound: bool = false) -> void:
	_scene = scene
	_is_boxed = is_boxed
	_is_rewound = is_rewound


func _perform() -> void:
	var pattern: Node2D = _scene.instantiate()
	(boxed if _is_boxed else self as Node2D).add_child(pattern)
	var player: AnimationPlayer = pattern.get_node(^"AnimationPlayer")
	if not _is_rewound:
		player.play(&"attack")
		await player.animation_finished
		return
	box.recorder.show_play()
	player.play(&"attack")
	await player.animation_finished
	box.recorder.show_rewind()
	player.play_backwards(&"attack")
	await player.animation_finished


func _exit_tree() -> void:
	super()
	box.recorder.turn_off()
