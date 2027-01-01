class_name MainMenu
extends Control

## Main menu screen with an editable top-left display name bar and mode buttons.

signal local_requested(display_name: String)
signal display_name_changed(display_name: String)

const TOP_CORNER_DROP_PX := 28.0
const TOP_CORNER_DROP_SEC := 0.26
const TOP_CORNER_DELAY_SEC := 0.16
const LIZARD_WALK_IN_SEC := 1.15
const LIZARD_OFFSCREEN_MARGIN_PX := 320.0
const SAFE_FRAME_HALF_WIDTH_PX := 640.0
const BLINK_MIN_INTERVAL_SEC := 3.5
const BLINK_MAX_INTERVAL_SEC := 6.5
const DOUBLE_BLINK_CHANCE := 0.2
const ANIM_IDLE := &"idle"
const ANIM_WALK := &"walk"
const ANIM_BLINKING_IDLE := &"blinking_idle"

var _saved_display_name := ""
var _is_editing_name := false
var _entrance_sequence := 0
var _pending_entrance_tweens := 0
var _status_sequence := 0
var _status_closing := false
var _lizard_sequence := 0
var _did_double_blink := false
var _entrance_tween: Tween
var _top_corners_tween: Tween
var _status_tween: Tween
var _lizard_walk_tween: Tween
var _blink_tween: Tween

@onready var _lizard_corner: Control = %LizardCorner
@onready var _lizard_sprite: AnimatedSprite2D = %LizardSprite
@onready var _logo: TextureRect = %Logo
@onready var _mode_buttons: HBoxContainer = %ModeButtons
@onready var _local_button: Button = %LocalButton
@onready var _online_button: Button = %OnlineButton
@onready var _profile_bar: Control = %ProfileBar
@onready var _utility_row: HBoxContainer = %UtilityRow
@onready var _how_to_play_button: Button = %HowToPlayButton
@onready var _settings_button: Button = %SettingsButton
@onready var _display_name_input: LineEdit = %DisplayNameInput
@onready var _edit_name_button: Button = %EditNameButton
@onready var _save_name_button: Button = %SaveNameButton
@onready var _status_note: PanelContainer = %StatusNote
@onready var _status_label: Label = %StatusLabel


func _ready() -> void:
	_display_name_input.text_changed.connect(_on_name_changed)
	_display_name_input.text_submitted.connect(_on_name_submitted)
	_display_name_input.editing_toggled.connect(_on_name_editing_toggled)
	_edit_name_button.pressed.connect(_on_edit_name_pressed)
	_save_name_button.pressed.connect(_on_save_name_pressed)
	_local_button.pressed.connect(_on_local_pressed)
	_how_to_play_button.pressed.connect(_on_utility_button_pressed)
	_settings_button.pressed.connect(_on_utility_button_pressed)
	for button: Button in [
		_local_button,
		_edit_name_button,
		_save_name_button,
		_how_to_play_button,
		_settings_button,
	]:
		button.button_down.connect(UiMotion.press_button.bind(button))
	_lizard_sprite.animation_finished.connect(_on_lizard_animation_finished)
	visibility_changed.connect(_on_visibility_changed)
	_set_editing_name(false)
	clear_message()
	if get_tree().current_scene == self:
		play_entrance()


func _input(event: InputEvent) -> void:
	if not visible or not _is_editing_name:
		return
	var press_position := Vector2.ZERO
	var is_press := false
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		is_press = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT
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
	if not check.ok:
		return
	_commit_display_name(check.value)


# Hides the nameplate and lizard behind the first-launch modal while keeping the hero steady.
func prepare_for_first_launch() -> void:
	if not is_node_ready():
		return
	_stop_entrance_motion()
	_stop_lizard_motion()
	_profile_bar.visible = false
	_lizard_corner.visible = false


func play_entrance() -> void:
	if not is_node_ready() or not visible:
		return
	_stop_entrance_motion()
	_entrance_sequence += 1
	_pending_entrance_tweens = 2
	# Block early taps on action rows without overriding MainMenu.set_interactable().
	_set_entrance_locked(true)
	var hero_pieces: Array[Control] = [_local_button, _online_button]
	_entrance_tween = UiMotion.fold_in(_logo, hero_pieces)
	_entrance_tween.finished.connect(
		_on_entrance_part_finished.bind(_entrance_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)
	_top_corners_tween = _create_top_corners_drop_in()
	_top_corners_tween.finished.connect(
		_on_entrance_part_finished.bind(_entrance_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)
	_play_lizard_walk_in()


func play_first_launch_welcome() -> void:
	if not is_node_ready() or not visible:
		return
	_stop_entrance_motion()
	_entrance_sequence += 1
	_pending_entrance_tweens = 1
	_profile_bar.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_entrance_tween = UiMotion.fold_in(_profile_bar)
	_entrance_tween.finished.connect(
		_on_entrance_part_finished.bind(_entrance_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)
	_play_lizard_walk_in()


func resume_idle() -> void:
	if not is_node_ready() or not visible:
		return
	_stop_entrance_motion()
	_stop_lizard_motion()
	_profile_bar.visible = true
	_lizard_corner.visible = true
	_schedule_next_blink()


func set_interactable(enabled: bool) -> void:
	if not enabled and is_node_ready() and _is_editing_name:
		_display_name_input.text = _saved_display_name
		_set_editing_name(false)
	focus_behavior_recursive = (
		Control.FOCUS_BEHAVIOR_INHERITED if enabled else Control.FOCUS_BEHAVIOR_DISABLED
	)
	mouse_behavior_recursive = (
		Control.MOUSE_BEHAVIOR_INHERITED if enabled else Control.MOUSE_BEHAVIOR_DISABLED
	)


func set_display_name(display_name: String) -> void:
	_saved_display_name = display_name
	_edit_name_button.text = display_name
	if _display_name_input.text != display_name:
		_display_name_input.text = display_name


func show_message(message: String) -> void:
	if message.is_empty():
		clear_message()
		return
	if _status_note.visible and not _status_closing and _status_label.text == message:
		return
	_stop_status_tween(false)
	_status_label.text = message
	if visible:
		_status_tween = UiMotion.fold_in(_status_note)
	else:
		_status_note.visible = true


func clear_message() -> void:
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


func _on_visibility_changed() -> void:
	if visible:
		return
	_stop_entrance_motion()
	_profile_bar.visible = true
	_stop_lizard_motion()
	_lizard_corner.visible = true
	_stop_status_tween(_status_closing)
	if _is_editing_name:
		_display_name_input.text = _saved_display_name
		_set_editing_name(false)


func _create_top_corners_drop_in() -> Tween:
	var tween := create_tween().set_parallel(true)
	for corner: Control in [_profile_bar, _utility_row]:
		corner.visible = true
		corner.offset_transform_enabled = true
		corner.offset_transform_position = Vector2(0.0, -TOP_CORNER_DROP_PX)
		corner.modulate.a = 0.0
		(
			tween
			. tween_property(corner, "offset_transform_position:y", 0.0, TOP_CORNER_DROP_SEC)
			. set_delay(TOP_CORNER_DELAY_SEC)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)
		(
			tween
			. tween_property(corner, "modulate:a", 1.0, TOP_CORNER_DROP_SEC)
			. set_delay(TOP_CORNER_DELAY_SEC)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_OUT)
		)
	return tween


func _stop_entrance_motion() -> void:
	_entrance_sequence += 1
	_pending_entrance_tweens = 0
	if _entrance_tween != null and _entrance_tween.is_valid():
		_entrance_tween.kill()
	if _top_corners_tween != null and _top_corners_tween.is_valid():
		_top_corners_tween.kill()
	_set_entrance_locked(false)
	for part: Control in [_logo, _local_button, _online_button, _profile_bar, _utility_row]:
		_reset_pose(part)


func _on_entrance_part_finished(sequence: int) -> void:
	if sequence != _entrance_sequence:
		return
	_pending_entrance_tweens -= 1
	if _pending_entrance_tweens <= 0:
		_set_entrance_locked(false)


func _set_entrance_locked(locked: bool) -> void:
	var mode := Control.MOUSE_BEHAVIOR_DISABLED if locked else Control.MOUSE_BEHAVIOR_INHERITED
	_mode_buttons.mouse_behavior_recursive = mode
	_profile_bar.mouse_behavior_recursive = mode
	_utility_row.mouse_behavior_recursive = mode


func _play_lizard_walk_in() -> void:
	_stop_lizard_motion()
	_lizard_corner.visible = true
	_lizard_corner.offset_transform_enabled = true
	var start_offset_px := (
		maxf(get_viewport_rect().size.x * 0.5 - SAFE_FRAME_HALF_WIDTH_PX, 0.0)
		+ LIZARD_OFFSCREEN_MARGIN_PX
	)
	_lizard_corner.offset_transform_position = Vector2(-start_offset_px, 0.0)
	_lizard_sprite.play(ANIM_WALK)
	_lizard_walk_tween = create_tween()
	(
		_lizard_walk_tween
		. tween_property(_lizard_corner, "offset_transform_position:x", 0.0, LIZARD_WALK_IN_SEC)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	_lizard_walk_tween.finished.connect(
		_on_lizard_walk_in_finished.bind(_lizard_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func _on_lizard_walk_in_finished(sequence: int) -> void:
	if sequence != _lizard_sequence or not visible:
		return
	_lizard_corner.offset_transform_position = Vector2.ZERO
	_lizard_sprite.play(ANIM_IDLE)
	_schedule_next_blink()


func _schedule_next_blink() -> void:
	if not visible:
		return
	if _blink_tween != null and _blink_tween.is_valid():
		_blink_tween.kill()
	_lizard_sequence += 1
	_blink_tween = create_tween()
	_blink_tween.tween_interval(randf_range(BLINK_MIN_INTERVAL_SEC, BLINK_MAX_INTERVAL_SEC))
	_blink_tween.finished.connect(
		_on_blink_timer_finished.bind(_lizard_sequence), CONNECT_ONE_SHOT | CONNECT_DEFERRED
	)


func _on_blink_timer_finished(sequence: int) -> void:
	if sequence != _lizard_sequence or not visible or _lizard_sprite.animation != ANIM_IDLE:
		return
	_did_double_blink = false
	_lizard_sprite.frame = 0
	_lizard_sprite.play(ANIM_BLINKING_IDLE)


func _on_lizard_animation_finished() -> void:
	if not visible or _lizard_sprite.animation != ANIM_BLINKING_IDLE:
		return
	if not _did_double_blink and randf() < DOUBLE_BLINK_CHANCE:
		_did_double_blink = true
		_lizard_sprite.frame = 0
		_lizard_sprite.play(ANIM_BLINKING_IDLE)
		return
	_did_double_blink = false
	_lizard_sprite.play(ANIM_IDLE)
	_schedule_next_blink()


func _stop_lizard_motion() -> void:
	_lizard_sequence += 1
	_did_double_blink = false
	if _lizard_walk_tween != null and _lizard_walk_tween.is_valid():
		_lizard_walk_tween.kill()
	if _blink_tween != null and _blink_tween.is_valid():
		_blink_tween.kill()
	_lizard_corner.offset_transform_position = Vector2.ZERO
	_lizard_sprite.play(ANIM_IDLE)


func _on_status_fold_out_finished(sequence: int) -> void:
	if sequence == _status_sequence:
		_status_closing = false
		_status_label.text = ""


func _set_editing_name(editing: bool) -> void:
	_is_editing_name = editing
	_edit_name_button.visible = not editing
	_display_name_input.visible = editing
	_display_name_input.editable = editing
	_display_name_input.selecting_enabled = editing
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

	_set_editing_name(false)
	clear_message()
	_commit_display_name(check.value)
	return true


func _commit_display_name(normalized: String) -> void:
	_edit_name_button.text = normalized
	if _display_name_input.text != normalized:
		_display_name_input.text = normalized
	if normalized == _saved_display_name:
		return
	_saved_display_name = normalized
	display_name_changed.emit(normalized)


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


# TEMP: No-op until How to Play (IV-122) and Settings (IV-126) screens are built.
func _on_utility_button_pressed() -> void:
	pass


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
