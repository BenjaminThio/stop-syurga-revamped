class_name Burst
extends CPUParticles2D
## A handful of square sparks. Removes itself when it is done.
##
## CPUParticles2D on purpose: a GPUParticles2D compiles its own shader the first time it emits,
## and that is the freeze this game used to have. CPU particles share one shader with everything.

const SCENE: PackedScene = preload("res://Instances/Effects/burst.tscn")


## Emits at the position of [param source], as its sibling, so it survives when the source is freed.
static func spawn(source: Node2D, burst_color: Color, count: int = 14) -> void:
	var burst: Burst = SCENE.instantiate()
	burst.color = burst_color
	burst.amount = count
	burst.top_level = true
	burst.global_position = source.global_position
	source.add_sibling.call_deferred(burst)


func _ready() -> void:
	finished.connect(queue_free)
	emitting = true
