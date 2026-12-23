class_name PostList
extends Control

## The list of posts a player picks from when they open a workstation.
##
## Saved posts come first, then the rest, each group in the order it was given. Each post is a
## PostListItem, which exists only while the list is shown. Picking a post or tapping Cancel
## hides the list.

signal post_picked(post_id: StringName)
signal cancelled

const ITEM_SCENE := preload("res://gameplay/workstations/post_list_item.tscn")
# Enough cards to fill the screen. The rest follow one per frame, because building a whole
# match's cards at once freezes a low-end phone.
const FIRST_ITEMS_COUNT := 4

# Posts that still need a card, in list order.
var _waiting_options: Array[PostOption] = []

@onready var _rows: VBoxContainer = %Rows
@onready var _empty_label: Label = %EmptyLabel
@onready var _cancel_button: Button = %CancelButton


## Saved posts first, then the rest. Keeps the given order inside each group.
static func order_saved_first(options: Array[PostOption]) -> Array[PostOption]:
	var saved: Array[PostOption] = []
	var others: Array[PostOption] = []
	for option: PostOption in options:
		if option.is_saved:
			saved.append(option)
		else:
			others.append(option)
	saved.append_array(others)
	return saved


func _ready() -> void:
	_cancel_button.pressed.connect(_on_cancel_pressed)
	visible = false


func _process(_delta: float) -> void:
	if not _waiting_options.is_empty():
		_add_next_item()


func show_options(options: Array[PostOption]) -> void:
	_clear_rows()
	_waiting_options = order_saved_first(options)
	for i: int in range(mini(FIRST_ITEMS_COUNT, options.size())):
		_add_next_item()
	_empty_label.visible = options.is_empty()
	visible = true


func close() -> void:
	_clear_rows()
	visible = false


func _add_next_item() -> void:
	var item: PostListItem = ITEM_SCENE.instantiate()
	_rows.add_child(item)
	item.show_option(_waiting_options.pop_front())
	item.picked.connect(_on_item_picked)


func _clear_rows() -> void:
	_waiting_options.clear()
	for item: Node in _rows.get_children():
		item.queue_free()


func _on_item_picked(post_id: StringName) -> void:
	close()
	post_picked.emit(post_id)


func _on_cancel_pressed() -> void:
	close()
	cancelled.emit()
