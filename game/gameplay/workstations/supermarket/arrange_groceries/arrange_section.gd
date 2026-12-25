class_name ArrangeSection
extends Control

## One part of the store to arrange, such as the fridge: drag every item to its own slot.
##
## A wrong slot only sends that item home.

signal item_placed
signal item_rejected
signal finished

@export var section_name: String

var _placed_count := 0
var _items: Array[GroceryItem] = []
var _slots: Array[GrocerySlot] = []

@onready var _items_parent: Control = %Items
@onready var _slots_parent: Control = %Slots


func _ready() -> void:
	for slot: GrocerySlot in _slots_parent.get_children():
		_slots.append(slot)
	for item: GroceryItem in _items_parent.get_children():
		_items.append(item)
		item.dropped.connect(_on_item_dropped)
		item.placed.connect(_on_item_placed)


## Puts every item back on the counter, in a new order.
func start() -> void:
	_placed_count = 0
	var homes: Array[Vector2] = []
	for item: GroceryItem in _items:
		homes.append(item.get_home_position())
	homes.shuffle()
	for index: int in _items.size():
		_items[index].set_home_position(homes[index])
		_items[index].reset()


## Freezes every item, so nothing finishes after the round has ended.
func stop() -> void:
	for item: GroceryItem in _items:
		item.stop()


func get_items() -> Array[GroceryItem]:
	return _items


func get_slots() -> Array[GrocerySlot]:
	return _slots


func _find_slot_under(item: GroceryItem) -> GrocerySlot:
	for slot: GrocerySlot in _slots:
		if slot.has_center_of(item):
			return slot
	return null


func _on_item_dropped(item: GroceryItem) -> void:
	var slot := _find_slot_under(item)
	if slot != null and slot.accepts(item):
		item.place(slot.get_center())
		item_placed.emit()
		return

	item.return_home()
	if slot != null:
		item_rejected.emit()


func _on_item_placed(_item: GroceryItem) -> void:
	_placed_count += 1
	if _placed_count == _items.size():
		finished.emit()
