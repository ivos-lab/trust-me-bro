class_name GrocerySlot
extends Control

## One gap on a shelf, with the picture of the grocery that fills it.
##
## The whole control accepts a drop, so it can be bigger than the gap and easy to hit.

# The shelf art is drawn at twice the size it shows on screen.
const ART_SCALE := 0.5
const FILL_SEC := 0.25
# The hint swells between these two, so it reads as a glow and not as a stocked item.
const HINT_DIM_ALPHA := 0.3
const HINT_BRIGHT_ALPHA := 0.65
const HINT_SWELL_SEC := 0.5

@export var expected_item: GroceryItem
@export var shelf_texture: Texture2D

var _is_filled := false
var _tween: Tween

@onready var _picture: TextureRect = %Picture


func _ready() -> void:
	_picture.texture = shelf_texture
	_picture.size = shelf_texture.get_size() * ART_SCALE
	_picture.position = (size - _picture.size) / 2.0
	empty()


## Takes the item off the shelf at once, ready for a new round.
func empty() -> void:
	_is_filled = false
	hide_hint()


## Fades the item in on the shelf, where it stays.
func fill() -> void:
	_stop_tween()
	_is_filled = true
	_tween = create_tween()
	_tween.tween_property(_picture, ^"modulate:a", 1.0, FILL_SEC)


## Makes a faint picture of the item glow in the gap.
func show_hint() -> void:
	if _is_filled:
		return

	_stop_tween()
	_picture.modulate.a = HINT_DIM_ALPHA
	_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_picture, ^"modulate:a", HINT_BRIGHT_ALPHA, HINT_SWELL_SEC)
	_tween.tween_property(_picture, ^"modulate:a", HINT_DIM_ALPHA, HINT_SWELL_SEC)


func hide_hint() -> void:
	if _is_filled:
		return

	_stop_tween()
	_picture.modulate.a = 0.0


func is_filled() -> bool:
	return _is_filled


func is_hint_visible() -> bool:
	return not _is_filled and _picture.modulate.a > 0.0


func accepts(item: GroceryItem) -> bool:
	return item == expected_item


func has_center_of(item: GroceryItem) -> bool:
	return get_global_rect().has_point(item.get_center())


func get_center() -> Vector2:
	return get_global_rect().get_center()


func _stop_tween() -> void:
	if _tween != null:
		_tween.kill()
