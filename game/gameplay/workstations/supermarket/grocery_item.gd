class_name GroceryItem
extends TextureRect

## One grocery the player drags with a finger.
##
## It only knows how to follow the finger, slide home, go into the bag and settle in a slot. The
## minigame decides when.

signal drag_started(item: GroceryItem)
signal dragged(item: GroceryItem)
signal dropped(item: GroceryItem)
signal packed(item: GroceryItem)
signal placed(item: GroceryItem)

const RETURN_SEC := 0.3
const HOP_SEC := 0.25
const DROP_SEC := 0.2
# Small enough to hide completely behind the front of the bag.
const PACKED_SCALE := 0.75
# Lifts the item over the front of the bag until it drops in.
const HELD_Z_INDEX := 1
const PLACE_SEC := 0.25
# Close to the size of the shelf picture that takes the item's place in a GrocerySlot.
const PLACED_SCALE := 0.6

var _is_dragging := false
var _is_packed := false
var _is_placed := false
# Where on the item the finger landed, so the item does not jump to the finger.
var _grab_point: Vector2
var _home_position: Vector2
var _tween: Tween


func _ready() -> void:
	_home_position = position
	pivot_offset = size / 2.0
	gui_input.connect(_on_gui_input)


## Puts the item back on the counter at once, ready for a new round.
func reset() -> void:
	stop()
	_is_packed = false
	_is_placed = false
	position = _home_position
	scale = Vector2.ONE
	z_index = 0
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP


## Lets go of the item and freezes it where it is.
func stop() -> void:
	_is_dragging = false
	if _tween != null:
		_tween.kill()


func return_home() -> void:
	stop()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, ^"position", _home_position, RETURN_SEC)
	_tween.tween_property(self, ^"z_index", 0, 0.0)


## Takes the item out of the player's hand, hops it over the bag and drops it inside.
##
## The bag needs a back drawn before the items and a front drawn after them.
func pack(bag_rect: Rect2) -> void:
	stop()
	_is_packed = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = HELD_Z_INDEX
	var inside := position + bag_rect.get_center() - get_center()
	var above := inside
	above.y -= (bag_rect.size.y + size.y * PACKED_SCALE) / 2.0
	_tween = create_tween().set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(self, ^"position", above, HOP_SEC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, ^"scale", Vector2.ONE * PACKED_SCALE, HOP_SEC)
	_tween.tween_property(self, ^"z_index", 0, 0.0)
	_tween.tween_property(self, ^"position", inside, DROP_SEC).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, ^"modulate:a", 0.0, 0.0)
	_tween.tween_callback(packed.emit.bind(self))


## Takes the item out of the player's hand and settles it in a slot, where it stays.
func place(slot_center: Vector2) -> void:
	stop()
	_is_placed = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var target := position + slot_center - get_center()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, ^"position", target, PLACE_SEC)
	_tween.parallel().tween_property(self, ^"scale", Vector2.ONE * PLACED_SCALE, PLACE_SEC)
	_tween.tween_callback(placed.emit.bind(self))


func is_placed() -> bool:
	return _is_placed


func is_packed() -> bool:
	return _is_packed


func get_home_position() -> Vector2:
	return _home_position


## Changes where the item starts and returns to. Call reset() afterwards to move it there.
func set_home_position(new_home: Vector2) -> void:
	_home_position = new_home


func get_center() -> Vector2:
	return get_global_transform() * (size / 2.0)


# Touches arrive here as mouse events, because Godot emulates the mouse from touch.
func _on_gui_input(event: InputEvent) -> void:
	if _is_packed or _is_placed:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start_drag(event.position)
		elif _is_dragging:
			_is_dragging = false
			dropped.emit(self)
	elif event is InputEventMouseMotion and _is_dragging:
		_follow_finger(event.position)


func _start_drag(grab_point: Vector2) -> void:
	stop()
	_is_dragging = true
	z_index = HELD_Z_INDEX
	_grab_point = grab_point
	move_to_front()
	drag_started.emit(self)


func _follow_finger(finger_point: Vector2) -> void:
	var limit := get_parent_area_size() - size
	position = (position + finger_point - _grab_point).clamp(Vector2.ZERO, limit)
	dragged.emit(self)
