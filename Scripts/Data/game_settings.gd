class_name GameSettings
extends Serializable
## The player's preferences.

var language: int = 0
var master_volume: float = 1.0
var bgm_volume: float = 1.0
var sfx_volume: float = 1.0
## Single attack mode: keep repeating the attack because the villain takes no damage.
var endless: bool = false
## Action name -> physical keycodes. Plain numbers are safe to load and never go stale,
## unlike the serialised InputEvent objects older versions stored.
var bindings: Dictionary = {}
