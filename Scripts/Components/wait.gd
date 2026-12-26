class_name Wait
extends RefCounted
## `await Wait.seconds(self, 1.5)`
##
## Unlike `get_tree().create_timer()` the pause belongs to a node: it stops while the node is paused
## and disappears together with it, so nothing wakes up in a scene that no longer exists.


static func seconds(node: Node, duration: float) -> Signal:
	var tween: Tween = node.create_tween()
	tween.tween_interval(duration)
	return tween.finished
