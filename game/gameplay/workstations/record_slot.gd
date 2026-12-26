class_name RecordSlot
extends Control

## Displays one workstation record view, a calm Nothing here card, or a Torn card.
##
## Kept as its own reusable scene so Compare records can mount two instances later.

const DEFAULT_TORN_TITLE := "This record was torn."
const DEFAULT_TORN_MESSAGE := "Check again to look for another record."

var _mounted_view: Control

@onready var _record_mount: Control = %RecordMount
@onready var _empty_state: Control = %EmptyState
@onready var _torn_state: Control = %TornState
@onready var _torn_title_label: Label = %TornTitleLabel
@onready var _torn_message_label: Label = %TornMessageLabel


func show_record(view: Control) -> void:
	_clear_mounted_view()
	_empty_state.visible = false
	_torn_state.visible = false
	_record_mount.visible = true
	if view == null:
		return
	if view.get_parent() != _record_mount:
		if view.get_parent() != null:
			view.get_parent().remove_child(view)
		_record_mount.add_child(view)
	_mounted_view = view


func show_nothing() -> void:
	_clear_mounted_view()
	_record_mount.visible = false
	_empty_state.visible = true
	_torn_state.visible = false


func show_torn(message: String = "", title: String = DEFAULT_TORN_TITLE) -> void:
	_clear_mounted_view()
	_record_mount.visible = false
	_empty_state.visible = false
	_torn_state.visible = true
	_torn_title_label.text = title
	_torn_message_label.text = DEFAULT_TORN_MESSAGE if message.is_empty() else message


func set_torn_message(message: String) -> void:
	_torn_message_label.text = message


func clear() -> void:
	_clear_mounted_view()
	_record_mount.visible = false
	_empty_state.visible = false
	_torn_state.visible = false


func _clear_mounted_view() -> void:
	if _mounted_view != null and is_instance_valid(_mounted_view):
		_mounted_view.queue_free()
	_mounted_view = null
