class_name ArrangeGroceriesMinigame
extends Control

## The Supermarket's arranging activity: open the box and drag each grocery to its gap on a shelf.
##
## A wrong gap only sends that item back to the box. Finishing says nothing about the post.

signal completed
signal closed

const PROMPT_CLOSED := "Tap the box to open it"
const PROMPT_OPENED := "Put each item on its shelf"
const PROMPT_PLACED := "Nice!"
const PROMPT_DONE := "All stocked!"
const OPEN_SEC := 0.25
# The opened box starts a little small, so it pops as the flaps fold out.
const OPEN_START_SCALE := 0.92
# Long enough to see the full shelves before the minigame ends.
const FINISH_PAUSE_SEC := 0.7

var _is_round_active := false
var _is_box_open := false
var _placed_count := 0
var _items: Array[GroceryItem] = []
var _slots: Array[GrocerySlot] = []
var _tween: Tween

@onready var _box_closed: TextureButton = %BoxClosed
@onready var _box_open: TextureRect = %BoxOpen
@onready var _slots_parent: Control = %Slots
@onready var _items_parent: Control = %Items
@onready var _prompt_label: Label = %PromptLabel
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	for slot: GrocerySlot in _slots_parent.get_children():
		_slots.append(slot)
	for item: GroceryItem in _items_parent.get_children():
		_items.append(item)
		item.drag_started.connect(_on_item_picked_up)
		item.dropped.connect(_on_item_dropped)
		item.placed.connect(_on_item_placed)
	_box_closed.pressed.connect(open_box)
	_close_button.pressed.connect(_on_close_pressed)
	visibility_changed.connect(_on_visibility_changed)
	start()


## Packs the groceries back into a closed box, in a new order, and begins a new round.
func start() -> void:
	_stop_round()
	_is_round_active = true
	_is_box_open = false
	_placed_count = 0
	for slot: GrocerySlot in _slots:
		slot.empty()
	_pack_box()
	_box_closed.show()
	_box_open.hide()
	_items_parent.hide()
	_prompt_label.text = PROMPT_CLOSED


## Shows the groceries inside the box, ready to drag.
func open_box() -> void:
	if not _is_round_active or _is_box_open:
		return

	_is_box_open = true
	_box_closed.hide()
	_box_open.show()
	_items_parent.show()
	_prompt_label.text = PROMPT_OPENED
	_box_open.scale = Vector2.ONE * OPEN_START_SCALE
	_items_parent.modulate.a = 0.0
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_box_open, ^"scale", Vector2.ONE, OPEN_SEC)
	_tween.tween_property(_items_parent, ^"modulate:a", 1.0, OPEN_SEC).set_trans(Tween.TRANS_LINEAR)


func is_box_open() -> bool:
	return _is_box_open


func get_items() -> Array[GroceryItem]:
	return _items


func get_slots() -> Array[GrocerySlot]:
	return _slots


func _pack_box() -> void:
	var homes: Array[Vector2] = []
	for item: GroceryItem in _items:
		homes.append(item.get_home_position())
	homes.shuffle()
	for index: int in _items.size():
		_items[index].set_home_position(homes[index])
		_items[index].reset()
		_items[index].show()


func _find_slot_for(item: GroceryItem) -> GrocerySlot:
	for slot: GrocerySlot in _slots:
		if slot.accepts(item):
			return slot
	return null


# A round that ended early must never send completed from an animation that was still playing.
func _stop_round() -> void:
	_is_round_active = false
	if _tween != null:
		_tween.kill()
	for item: GroceryItem in _items:
		item.stop()
	for slot: GrocerySlot in _slots:
		slot.hide_hint()


func _finish_round() -> void:
	_is_round_active = false
	completed.emit()


func _on_item_picked_up(item: GroceryItem) -> void:
	_find_slot_for(item).show_hint()


func _on_item_dropped(item: GroceryItem) -> void:
	var slot := _find_slot_for(item)
	slot.hide_hint()
	if not slot.has_center_of(item):
		item.return_home()
		return

	slot.fill()
	item.place(slot.get_center())
	_prompt_label.text = PROMPT_PLACED


# The shelf picture has faded in underneath, so the box picture can go.
func _on_item_placed(item: GroceryItem) -> void:
	item.hide()
	_placed_count += 1
	if _placed_count < _items.size():
		return

	_prompt_label.text = PROMPT_DONE
	_tween = create_tween()
	_tween.tween_interval(FINISH_PAUSE_SEC)
	_tween.tween_callback(_finish_round)


func _on_close_pressed() -> void:
	_stop_round()
	closed.emit()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_stop_round()
