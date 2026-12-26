class_name AttackSpec
extends RefCounted
## One line of the [AttackCatalog].

## Shown in the single attack menu.
var title: String
var box_area: Rect2
var soul_form: Soul.Form
## Seconds before the first bullet.
var lead_in: float
## Returns a new [BattleAttack].
var create: Callable


func _init(new_title: String, new_box_area: Rect2, new_soul_form: Soul.Form, new_lead_in: float, new_create: Callable) -> void:
	title = new_title
	box_area = new_box_area
	soul_form = new_soul_form
	lead_in = new_lead_in
	create = new_create
