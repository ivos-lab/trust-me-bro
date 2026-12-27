class_name DisplayNameModal
extends Control

## First-launch modal that collects a valid display name before main menu use.

signal display_name_submitted(display_name: String)

var _base_bottom_margin_px := 0
var _last_keyboard_height_px := -1
var _is_closing := false
var _modal_sequence := 0
var _motion_tween: Tween

@onready var _margin: MarginContainer = %Margin
@onready var _modal_card: PanelContainer = %ModalCard
@onready var _title_label: Label = %TitleLabel
@onready var _display_name_input: LineEdit = %DisplayNameInput
@onready var _continue_button: Button = %ContinueButton
@onready var _error_label: Label = %ErrorLabel


func _ready() -> void:
	_base_bottom_margin_px = _margin.get_theme_constant("margin_bottom")
	_continue_button.button_down.connect(UiMotion.press_button.bind(_continue_button))
	_continue_button.pressed.connect(_submit_name)
	_display_name_input.text_submitted.connect(_on_text_submitted)
	_display_name_input.text_changed.connect(_on_text_changed)
	_set_error("")
	set_process(visible and _has_virtual_keyboard())
	if get_tree().current_scene == self:
		open()


func _process(_delta: float) -> void:
	_update_keyboard_margin()


func open() -> void:
	_reset_card_state(false)
	_display_name_input.text = ""
	_set_error("")
	# Ignore early Continue taps until the modal card finishes folding in.
	_continue_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	set_process(_has_virtual_keyboard())
	if _has_virtual_keyboard():
		_last_keyboard_height_px = -1
		_update_keyboard_margin()
	var pieces: Array[Control] = [_title_label, _display_name_input, _continue_button]
	_motion_tween = UiMotion.fold_in(_modal_card, pieces)
	_motion_tween.finished.connect(
		_on_fold_in_finished.bind(_modal_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func close() -> void:
	_reset_card_state(false)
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
	if not visible or _is_closing:
		return
	var check := LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok:
		_set_error(check.message)
		return
	_reset_card_state(true)
	_display_name_input.text = check.value
	_set_error("")
	_motion_tween = UiMotion.fold_out(_modal_card)
	_motion_tween.finished.connect(
		_on_fold_out_finished.bind(_modal_sequence, check.value),
		CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func _on_fold_in_finished(sequence: int) -> void:
	if sequence == _modal_sequence and not _is_closing and visible:
		_continue_button.mouse_filter = Control.MOUSE_FILTER_STOP


func _on_fold_out_finished(sequence: int, display_name: String) -> void:
	if sequence == _modal_sequence:
		close()
		display_name_submitted.emit(display_name)


func _reset_card_state(closing: bool) -> void:
	_is_closing = closing
	_modal_sequence += 1
	if _display_name_input.has_focus():
		_display_name_input.release_focus()
	if _motion_tween != null and _motion_tween.is_valid():
		_motion_tween.kill()
	_modal_card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_continue_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_card.visible = true
	for part: Control in [_modal_card, _title_label, _display_name_input, _continue_button]:
		part.offset_transform_scale = Vector2.ONE
		part.offset_transform_rotation = 0.0
