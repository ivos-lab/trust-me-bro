class_name MainMenu
extends Control
## Main menu screen with an editable top-left display name bar and mode buttons.

signal local_requested(display_name: String)
signal display_name_changed(display_name: String)

var _saved_display_name := ""
var _is_editing_name := false

@onready var _profile_bar: Control = %ProfileBar
@onready var _display_name_input: LineEdit = %DisplayNameInput
@onready var _edit_name_button: Button = %EditNameButton
@onready var _save_name_button: Button = %SaveNameButton
@onready var _local_button: Button = %LocalButton
@onready var _status_label: Label = %StatusLabel


func _ready() -> void:
	_display_name_input.text_changed.connect(_on_name_changed)
	_display_name_input.text_submitted.connect(_on_name_submitted)
	_display_name_input.editing_toggled.connect(_on_name_editing_toggled)
	_edit_name_button.pressed.connect(_on_edit_name_pressed)
	_save_name_button.pressed.connect(_on_save_name_pressed)
	_local_button.pressed.connect(_on_local_pressed)
	_set_editing_name(false)
	clear_message()


func _input(event: InputEvent) -> void:
	if not visible or not _is_editing_name:
		return
	var press_position := Vector2.ZERO
	var is_press := false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		is_press = mouse_event.pressed
		press_position = mouse_event.position
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		is_press = touch_event.pressed
		press_position = touch_event.position
	if is_press and not _profile_bar.get_global_rect().has_point(press_position):
		_finish_name_edit()


func _notification(what: int) -> void:
	if (
		what != NOTIFICATION_APPLICATION_PAUSED
		and what != NOTIFICATION_APPLICATION_FOCUS_OUT
		and what != NOTIFICATION_WM_CLOSE_REQUEST
	):
		return
	if not is_node_ready() or not visible or not _is_editing_name:
		return
	if _display_name_input.text == _saved_display_name:
		return
	var check := LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok or check.value == _saved_display_name:
		return
	_display_name_input.text = check.value
	_saved_display_name = check.value
	display_name_changed.emit(check.value)


func set_interactable(enabled: bool) -> void:
	if not enabled and is_node_ready() and _is_editing_name:
		_set_editing_name(false)
	focus_behavior_recursive = (
		Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
	)
	mouse_behavior_recursive = (
		Control.MOUSE_BEHAVIOR_INHERITED if enabled else Control.MOUSE_BEHAVIOR_DISABLED
	)


func set_display_name(display_name: String) -> void:
	_saved_display_name = display_name
	if _display_name_input.text != display_name:
		_display_name_input.text = display_name


func show_message(message: String) -> void:
	_status_label.text = message


func clear_message() -> void:
	_status_label.text = ""


func _set_editing_name(editing: bool) -> void:
	_is_editing_name = editing
	_display_name_input.editable = editing
	_display_name_input.selecting_enabled = editing
	_edit_name_button.visible = not editing
	_save_name_button.visible = editing
	if editing:
		_display_name_input.grab_focus()
		_display_name_input.caret_column = _display_name_input.text.length()
	elif _display_name_input.has_focus():
		_display_name_input.release_focus()


func _finish_name_edit() -> bool:
	var check := LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok:
		show_message(check.message)
		return false

	if _display_name_input.text != check.value:
		_display_name_input.text = check.value
	_set_editing_name(false)
	if check.value == _saved_display_name:
		clear_message()
		return true

	clear_message()
	_saved_display_name = check.value
	display_name_changed.emit(check.value)
	return true


func _on_edit_name_pressed() -> void:
	_set_editing_name(true)


func _on_save_name_pressed() -> void:
	_finish_name_edit()


func _on_name_changed(new_text: String) -> void:
	if LobbyRules.validate_display_name(new_text).ok:
		clear_message()


func _on_name_submitted(_new_text: String) -> void:
	_finish_name_edit()


func _on_name_editing_toggled(toggled_on: bool) -> void:
	if not toggled_on and visible and _is_editing_name:
		_finish_name_edit()


func _on_local_pressed() -> void:
	if _is_editing_name and not _finish_name_edit():
		return
	var check := LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok:
		show_message(check.message)
		return
	local_requested.emit(check.value)
