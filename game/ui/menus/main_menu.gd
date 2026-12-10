class_name MainMenu
extends Control
## Main menu screen with an auto-saving display name input and mode buttons.

signal local_requested(display_name: String)
signal display_name_changed(display_name: String)

var _saved_display_name := ""

@onready var _display_name_input: LineEdit = %DisplayNameInput
@onready var _local_button: Button = %LocalButton
@onready var _status_label: Label = %StatusLabel


func _ready() -> void:
	_display_name_input.text_changed.connect(_on_name_changed)
	_display_name_input.text_submitted.connect(_on_name_submitted)
	_display_name_input.editing_toggled.connect(_on_name_editing_toggled)
	_local_button.pressed.connect(_on_local_pressed)
	clear_message()


func _input(event: InputEvent) -> void:
	if not visible or not _display_name_input.has_focus():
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
	if is_press and not _display_name_input.get_global_rect().has_point(press_position):
		_display_name_input.release_focus()


func _notification(what: int) -> void:
	if (
		what != NOTIFICATION_APPLICATION_PAUSED
		and what != NOTIFICATION_APPLICATION_FOCUS_OUT
		and what != NOTIFICATION_WM_CLOSE_REQUEST
	):
		return
	if not is_node_ready() or not visible:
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
	if not enabled and is_node_ready() and _display_name_input.has_focus():
		_display_name_input.release_focus()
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


func _save_edited_name() -> void:
	var check := LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok:
		show_message(check.message)
		return

	if _display_name_input.text != check.value:
		_display_name_input.text = check.value
	if check.value == _saved_display_name:
		return

	clear_message()
	_saved_display_name = check.value
	display_name_changed.emit(check.value)


func _on_name_changed(new_text: String) -> void:
	if LobbyRules.validate_display_name(new_text).ok:
		clear_message()


func _on_name_submitted(_new_text: String) -> void:
	_save_edited_name()
	_display_name_input.release_focus()


func _on_name_editing_toggled(toggled_on: bool) -> void:
	if not toggled_on and visible:
		_save_edited_name()


func _on_local_pressed() -> void:
	var check := LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok:
		show_message(check.message)
		return

	if _display_name_input.text != check.value:
		_display_name_input.text = check.value
	if check.value != _saved_display_name:
		clear_message()
		_saved_display_name = check.value
		display_name_changed.emit(check.value)
	local_requested.emit(check.value)
