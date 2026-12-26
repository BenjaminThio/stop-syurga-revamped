class_name CreditsSection
extends VBoxContainer
## One role in the credits with the people behind it.

@onready var _role: Label = %Role
## Also the template for all further names.
@onready var _name: Label = %Name


func setup(role: StringName, names: PackedStringArray) -> void:
	_role.text = role
	_name.text = names[0]
	for index: int in range(1, names.size()):
		var next_name: Label = _name.duplicate()
		next_name.text = names[index]
		_name.get_parent().add_child(next_name)
