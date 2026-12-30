@tool
class_name CharacterHeadIcon
extends TextureRect

## Cropped lizard head icon tinted by character color_id for voting and UI screens.

@export var color_id := &"":
	set(value):
		color_id = value
		_apply_color()


func _ready() -> void:
	_apply_color()


func _notification(what: int) -> void:
	if not Engine.is_editor_hint():
		return
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		material = null
	elif what == NOTIFICATION_EDITOR_POST_SAVE:
		_apply_color()


func set_color(new_color_id: StringName) -> void:
	color_id = new_color_id


func _apply_color() -> void:
	material = CharacterColorMaterials.get_material(color_id)
