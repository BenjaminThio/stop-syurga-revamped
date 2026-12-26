extends Node
## Compiles every script and instantiates every scene, then quits.
##
## Run it with:  godot --headless --path . res://Tests/check_all.tscn

const FOLDERS: PackedStringArray = ["res://Scripts", "res://Scenes", "res://Instances", "res://EasterEgg", "res://Tests"]


func _ready() -> void:
	var scripts: int = 0
	var scenes: int = 0
	var failures: int = 0
	for path: String in _files(FOLDERS):
		if path.ends_with(".gd"):
			scripts += 1
			var script: GDScript = load(path)
			if script == null or not (script.can_instantiate() or script.is_abstract()):
				failures += 1
				printerr("BROKEN SCRIPT ", path)
		elif path.ends_with(".tscn"):
			scenes += 1
			var scene: PackedScene = load(path)
			var instance: Node = scene.instantiate() if scene != null else null
			if instance == null:
				failures += 1
				printerr("BROKEN SCENE ", path)
			else:
				instance.free()
	print("Checked %d scripts and %d scenes: %d failures" % [scripts, scenes, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _files(folders: PackedStringArray) -> PackedStringArray:
	var result: PackedStringArray = []
	for folder: String in folders:
		for file: String in DirAccess.get_files_at(folder):
			result.append(folder.path_join(file))
		var subfolders: PackedStringArray = []
		for subfolder: String in DirAccess.get_directories_at(folder):
			subfolders.append(folder.path_join(subfolder))
		result.append_array(_files(subfolders))
	return result
