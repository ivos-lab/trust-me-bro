class_name PostList
extends Control

## The list of posts a player picks from when they open a workstation.
##
## Saved posts come first, then the rest, each group in the order it was given. Each post is a
## PostListItem, which exists only while the list is shown. Picking a post or tapping Cancel
## hides the list.

signal post_picked(post_id: StringName)
signal cancelled

const ITEM_SCENE: PackedScene = preload("res://gameplay/workstations/post_list_item.tscn")

@onready var _rows: VBoxContainer = %Rows
@onready var _empty_label: Label = %EmptyLabel
@onready var _cancel_button: Button = %CancelButton


func _ready() -> void:
	_cancel_button.pressed.connect(_on_cancel_pressed)
	visible = false


func show_options(p_options: Array[PostOption]) -> void:
	_clear_rows()
	for option: PostOption in order_saved_first(p_options):
		var item := ITEM_SCENE.instantiate() as PostListItem
		_rows.add_child(item)
		item.show_option(option)
		item.picked.connect(_on_item_picked)
	_empty_label.visible = p_options.is_empty()
	visible = true


func close() -> void:
	_clear_rows()
	visible = false


## Saved posts first, then the rest. Keeps the given order inside each group.
static func order_saved_first(p_options: Array[PostOption]) -> Array[PostOption]:
	var saved: Array[PostOption] = []
	var others: Array[PostOption] = []
	for option: PostOption in p_options:
		if option.is_saved:
			saved.append(option)
		else:
			others.append(option)
	saved.append_array(others)
	return saved


func _clear_rows() -> void:
	for item: Node in _rows.get_children():
		item.queue_free()


func _on_item_picked(p_post_id: StringName) -> void:
	close()
	post_picked.emit(p_post_id)


func _on_cancel_pressed() -> void:
	close()
	cancelled.emit()
