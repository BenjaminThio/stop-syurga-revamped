class_name BattleLayout
extends RefCounted
## Where the main characters stand when a battle begins, in screen pixels.
##
## The encounter scene drops them exactly here before it hands over to the battle scene, so the
## player never sees them jump. If the battle scene is rearranged, change these numbers too.

## On the FIGHT button.
const SOUL_POSITION: Vector2 = Vector2(212.945, 596.0)
const SOUL_SCALE: Vector2 = Vector2(1.12, 1.12)
const VILLAIN_POSITION: Vector2 = Vector2(576.0, 160.0)
const VILLAIN_SCALE: Vector2 = Vector2(0.3, 0.3)
