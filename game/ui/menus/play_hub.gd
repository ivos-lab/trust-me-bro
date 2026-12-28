class_name PlayHub
extends Control

## Local-play hub where players host a new lobby or join one by code.

signal back_requested
signal create_lobby_requested
signal join_lobby_requested(lobby_code: String)

const TOP_BAR_DROP_PX := 24.0
const TOP_BAR_DROP_SEC := 0.24
const TOP_BAR_DELAY_SEC := 0.08
const KEYBOARD_CLEARANCE_PX := 24.0

var _is_busy := false
var _last_keyboard_height_px := -1
var _entrance_sequence := 0
var _pending_entrance_tweens := 0
var _status_sequence := 0
var _status_closing := false
var _entrance_tween: Tween
var _top_bar_tween: Tween
var _status_tween: Tween

@onready var _margin: MarginContainer = %Margin
@onready var _top_bar: Control = %TopBar
@onready var _back_button: Button = %BackButton
@onready var _panels_row: HBoxContainer = %PanelsRow
@onready var _host_panel: PanelContainer = %HostPanel
@onready var _join_panel: PanelContainer = %JoinPanel
@onready var _create_lobby_button: Button = %CreateLobbyButton
@onready var _lobby_code_input: LineEdit = %LobbyCodeInput
@onready var _join_lobby_button: Button = %JoinLobbyButton
@onready var _status_note: PanelContainer = %StatusNote
@onready var _status_label: Label = %StatusLabel


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)
	_create_lobby_button.pressed.connect(_on_create_pressed)
	_join_lobby_button.pressed.connect(_on_join_pressed)
	for button: Button in [_back_button, _create_lobby_button, _join_lobby_button]:
		button.button_down.connect(UiMotion.press_button.bind(button))
	_lobby_code_input.text_submitted.connect(_on_code_submitted)
	_lobby_code_input.text_changed.connect(_on_code_changed)
	visibility_changed.connect(_on_visibility_changed)
	_stop_status_tween(true)
	set_process(visible and _has_virtual_keyboard())
	if get_tree().current_scene == self:
		play_entrance()


func _process(_delta: float) -> void:
	_update_keyboard_margin()


func prepare() -> void:
	_lobby_code_input.text = ""
	_set_busy(false)
	_stop_status_tween(true)


func play_entrance() -> void:
	if not is_node_ready() or not visible:
		return
	_stop_entrance_motion()
	_entrance_sequence += 1
	_pending_entrance_tweens = 2
	_set_entrance_locked(true)
	var trailing_cards: Array[Control] = [_join_panel]
	_entrance_tween = UiMotion.fold_in(_host_panel, trailing_cards)
	_entrance_tween.finished.connect(
		_on_entrance_part_finished.bind(_entrance_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)
	_top_bar_tween = _create_top_bar_drop_in()
	_top_bar_tween.finished.connect(
		_on_entrance_part_finished.bind(_entrance_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func show_error(message: String) -> void:
	_set_busy(false)
	_show_status(message)


func _set_busy(busy: bool, join_text: String = "Join Lobby") -> void:
	_is_busy = busy
	_create_lobby_button.disabled = busy
	_join_lobby_button.disabled = busy
	_lobby_code_input.editable = not busy
	_join_lobby_button.text = join_text
	if busy and _lobby_code_input.has_focus():
		_lobby_code_input.release_focus()


func _on_back_pressed() -> void:
	_set_busy(false)
	_stop_status_tween(true)
	back_requested.emit()


func _on_create_pressed() -> void:
	if _is_busy:
		return
	_set_busy(true)
	_show_status("Creating lobby...")
	create_lobby_requested.emit()


func _on_code_submitted(_text: String) -> void:
	_on_join_pressed()


func _on_code_changed(new_text: String) -> void:
	var upper := new_text.to_upper()
	if upper != new_text:
		var caret := _lobby_code_input.caret_column
		_lobby_code_input.text = upper
		_lobby_code_input.caret_column = mini(caret, upper.length())
	if not _is_busy and not upper.strip_edges().is_empty():
		_clear_status()


func _on_join_pressed() -> void:
	if _is_busy:
		return

	var code_check: LobbyRules.ValidationResult = LobbyRules.validate_lobby_code(
		_lobby_code_input.text
	)
	if not code_check.ok:
		_show_status(code_check.message)
		return

	_lobby_code_input.text = code_check.value
	_set_busy(true, "Connecting...")
	_show_status("Connecting to lobby...")
	join_lobby_requested.emit(code_check.value)


func _on_visibility_changed() -> void:
	if visible:
		set_process(_has_virtual_keyboard())
		if _has_virtual_keyboard():
			_last_keyboard_height_px = -1
			_update_keyboard_margin()
		return
	_stop_entrance_motion()
	_stop_status_tween(true)
	if _lobby_code_input.has_focus():
		_lobby_code_input.release_focus()
	set_process(false)
	_last_keyboard_height_px = -1
	_margin.offset_top = 0.0
	_margin.offset_bottom = 0.0


func _has_virtual_keyboard() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD)


func _update_keyboard_margin() -> void:
	var keyboard_height_px := DisplayServer.virtual_keyboard_get_height()
	if keyboard_height_px == _last_keyboard_height_px:
		return
	_last_keyboard_height_px = keyboard_height_px
	var lift_px := 0.0
	if keyboard_height_px > 0:
		var viewport_height := get_viewport_rect().size.y
		var window_height_px := maxi(1, DisplayServer.window_get_size().y)
		var keyboard_ui_px := float(keyboard_height_px) * viewport_height / float(window_height_px)
		var input_rect := _lobby_code_input.get_global_rect()
		var rest_input_top := input_rect.position.y - _margin.offset_top
		var rest_input_bottom := input_rect.end.y - _margin.offset_top
		var max_lift := maxf(rest_input_top - KEYBOARD_CLEARANCE_PX, 0.0)
		var visible_bottom := viewport_height - keyboard_ui_px - KEYBOARD_CLEARANCE_PX
		var needed_lift := maxf(rest_input_bottom - visible_bottom, 0.0)
		lift_px = minf(needed_lift, max_lift)
	_margin.offset_top = -lift_px
	_margin.offset_bottom = -lift_px


func _create_top_bar_drop_in() -> Tween:
	_top_bar.offset_transform_enabled = true
	_top_bar.offset_transform_position = Vector2(0.0, -TOP_BAR_DROP_PX)
	_top_bar.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	(
		tween
		. tween_property(_top_bar, "offset_transform_position:y", 0.0, TOP_BAR_DROP_SEC)
		. set_delay(TOP_BAR_DELAY_SEC)
		. set_trans(Tween.TRANS_BACK)
		. set_ease(Tween.EASE_OUT)
	)
	(
		tween
		. tween_property(_top_bar, "modulate:a", 1.0, TOP_BAR_DROP_SEC)
		. set_delay(TOP_BAR_DELAY_SEC)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	return tween


func _stop_entrance_motion() -> void:
	_entrance_sequence += 1
	_pending_entrance_tweens = 0
	if _entrance_tween != null and _entrance_tween.is_valid():
		_entrance_tween.kill()
	if _top_bar_tween != null and _top_bar_tween.is_valid():
		_top_bar_tween.kill()
	_set_entrance_locked(false)
	for part: Control in [_host_panel, _join_panel, _top_bar]:
		_reset_pose(part)


func _on_entrance_part_finished(sequence: int) -> void:
	if sequence != _entrance_sequence:
		return
	_pending_entrance_tweens -= 1
	if _pending_entrance_tweens <= 0:
		_set_entrance_locked(false)


func _set_entrance_locked(locked: bool) -> void:
	var mode := Control.MOUSE_BEHAVIOR_DISABLED if locked else Control.MOUSE_BEHAVIOR_INHERITED
	_top_bar.mouse_behavior_recursive = mode
	_panels_row.mouse_behavior_recursive = mode


func _show_status(message: String) -> void:
	if message.is_empty():
		_clear_status()
		return
	if _status_note.visible and not _status_closing and _status_label.text == message:
		return
	_stop_status_tween(false)
	_status_label.text = message
	if visible:
		_status_tween = UiMotion.fold_in(_status_note)
	else:
		_status_note.visible = true


func _clear_status() -> void:
	if _status_closing:
		return
	if not _status_note.visible or not visible:
		_stop_status_tween(true)
		return
	_stop_status_tween(false)
	_status_closing = true
	_status_tween = UiMotion.fold_out(_status_note)
	_status_tween.finished.connect(
		_on_status_fold_out_finished.bind(_status_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func _on_status_fold_out_finished(sequence: int) -> void:
	if sequence == _status_sequence:
		_status_closing = false
		_status_label.text = ""


func _stop_status_tween(hide_note: bool) -> void:
	_status_sequence += 1
	_status_closing = false
	if _status_tween != null and _status_tween.is_valid():
		_status_tween.kill()
	_status_note.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_reset_pose(_status_note)
	if hide_note:
		_status_note.hide()
		_status_label.text = ""


func _reset_pose(part: Control) -> void:
	part.offset_transform_scale = Vector2.ONE
	part.offset_transform_rotation = 0.0
	part.offset_transform_position = Vector2.ZERO
	part.modulate.a = 1.0
