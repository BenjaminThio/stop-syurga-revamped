class_name Serializable
extends RefCounted
## Turns the typed variables of a script into a Dictionary and back.
##
## Unknown keys are ignored and missing keys keep their default, so a save file written by an older
## (or newer) version of the game always loads.


func to_dictionary() -> Dictionary:
	var result: Dictionary = {}
	for property: Dictionary in _own_properties():
		var key: String = property.name
		result[key] = get(key)
	return result


func from_dictionary(source: Dictionary) -> void:
	for property: Dictionary in _own_properties():
		var key: String = property.name
		if not source.has(key):
			continue
		var value: Variant = source[key]
		var type: int = property.type
		if typeof(value) == type:
			set(key, value)
		elif (type == TYPE_FLOAT and value is int) or (type == TYPE_INT and value is float):
			set(key, type_convert(value, type))


func _own_properties() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for property: Dictionary in get_property_list():
		var usage: int = property.usage
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			result.append(property)
	return result
