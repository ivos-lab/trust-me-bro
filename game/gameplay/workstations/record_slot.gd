class_name RecordSlot
extends Control

## Displays one workstation record view, a calm Nothing here card, or a Torn card.
##
## Kept as its own reusable scene so Compare records can mount two instances later.

const DEFAULT_TORN_TITLE := "This record was torn."
const DEFAULT_TORN_MESSAGE := "Check again to look for another record."

var _mounted_view: Control
var _tear_tween: Tween

@onready var _record_mount: Control = %RecordMount
@onready var _empty_state: Control = %EmptyState
@onready var _torn_state: Control = %TornState
@onready var _torn_title_label: Label = %TornTitleLabel
@onready var _torn_message_label: Label = %TornMessageLabel


func show_record(view: Control) -> void:
	var replacing := _has_content()
	clear()
	if replacing:
		UiMotion.fold_in(_record_mount)
	_record_mount.visible = true
	if view == null:
		return
	if view.get_parent() != _record_mount:
		if view.get_parent() != null:
			view.get_parent().remove_child(view)
		_record_mount.add_child(view)
	_mounted_view = view


func show_nothing() -> void:
	var replacing := _has_content()
	clear()
	_empty_state.show()
	if replacing:
		UiMotion.fold_in(_empty_state)


func show_torn(message: String = "", title: String = DEFAULT_TORN_TITLE) -> void:
	if _mounted_view != null and _tear_tween == null:
		var custom_tween: Tween = (
			_mounted_view.play_tear_animation() if _mounted_view is RecordView else null
		)
		_tear_tween = (
			custom_tween if custom_tween != null else UiMotion.fold_out(_record_mount)
		)
		_tear_tween.finished.connect(_reveal_torn)
	elif _tear_tween == null and not _torn_state.visible:
		_empty_state.hide()
		UiMotion.fold_in(_torn_state)
	_torn_title_label.text = title
	_torn_message_label.text = DEFAULT_TORN_MESSAGE if message.is_empty() else message


func set_torn_message(message: String) -> void:
	_torn_message_label.text = message


func clear() -> void:
	if _tear_tween != null:
		_tear_tween.finished.disconnect(_reveal_torn)
		_tear_tween.custom_step(UiMotion.FINISH_SEC)
		_tear_tween = null
	_clear_mounted_view()
	_record_mount.visible = false
	_empty_state.visible = false
	_torn_state.visible = false


func _has_content() -> bool:
	return _record_mount.visible or _empty_state.visible or _torn_state.visible


func _reveal_torn() -> void:
	_tear_tween = null
	_clear_mounted_view()
	UiMotion.fold_in(_torn_state)


func _clear_mounted_view() -> void:
	if _mounted_view != null and is_instance_valid(_mounted_view):
		_mounted_view.hide()
		_mounted_view.queue_free()
	_mounted_view = null
