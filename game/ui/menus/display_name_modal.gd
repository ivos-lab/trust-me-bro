class_name DisplayNameModal
extends Control

## First-launch modal that collects a valid display name before main menu use.

signal display_name_submitted(display_name: String)

var _base_bottom_margin_px := 0
var _last_keyboard_height_px := -1

@onready var _margin: MarginContainer = %Margin
@onready var _display_name_input: LineEdit = %DisplayNameInput
@onready var _continue_button: Button = %ContinueButton
@onready var _error_label: Label = %ErrorLabel


func _ready() -> void:
	_base_bottom_margin_px = _margin.get_theme_constant("margin_bottom")
	_continue_button.pressed.connect(_submit_name)
	_display_name_input.text_submitted.connect(_on_text_submitted)
	_display_name_input.text_changed.connect(_on_text_changed)
	_set_error("")
	set_process(visible and _has_virtual_keyboard())


func _process(_delta: float) -> void:
	_update_keyboard_margin()


func open() -> void:
	_display_name_input.text = ""
	_set_error("")
	visible = true
	if _has_virtual_keyboard():
		_last_keyboard_height_px = -1
		_update_keyboard_margin()
		set_process(true)


func close() -> void:
	if _display_name_input.has_focus():
		_display_name_input.release_focus()
	visible = false
	set_process(false)


func _has_virtual_keyboard() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD)


func _update_keyboard_margin() -> void:
	var keyboard_height_px := DisplayServer.virtual_keyboard_get_height()
	if keyboard_height_px == _last_keyboard_height_px:
		return
	_last_keyboard_height_px = keyboard_height_px
	var bottom_margin_px := _base_bottom_margin_px
	if keyboard_height_px > 0:
		var window_height_px := maxi(1, DisplayServer.window_get_size().y)
		var keyboard_ui_px := int(
			ceilf(float(keyboard_height_px) * get_viewport_rect().size.y / float(window_height_px))
		)
		bottom_margin_px += keyboard_ui_px
	_margin.add_theme_constant_override("margin_bottom", bottom_margin_px)


func _set_error(message: String) -> void:
	_error_label.text = message
	_error_label.visible = not message.is_empty()


func _on_text_changed(_new_text: String) -> void:
	_set_error("")


func _on_text_submitted(_new_text: String) -> void:
	_submit_name()


func _submit_name() -> void:
	if not visible:
		return

	var check := LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok:
		_set_error(check.message)
		return

	_display_name_input.text = check.value
	_set_error("")
	close()
	display_name_submitted.emit(check.value)
