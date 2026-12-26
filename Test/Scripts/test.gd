extends Node2D

func _ready():
	$Label.text = Autowrap.smart_autowrap("The air is filled with the essence of freedom.", 16, $ColorRect)
