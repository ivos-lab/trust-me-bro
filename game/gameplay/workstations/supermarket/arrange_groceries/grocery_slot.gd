class_name GrocerySlot
extends Control

## One place on a fridge, crate or shelf, with a faded outline of the item that belongs there.
##
## The whole control accepts a drop, so it can be bigger than the outline and easy to hit.

@export var expected_item: GroceryItem

@onready var _outline: TextureRect = %Outline


func _ready() -> void:
	_outline.texture = expected_item.texture


func accepts(item: GroceryItem) -> bool:
	return item == expected_item


func has_center_of(item: GroceryItem) -> bool:
	return get_global_rect().has_point(item.get_center())


func get_center() -> Vector2:
	return get_global_rect().get_center()
