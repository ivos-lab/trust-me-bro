class_name WorkstationShell
extends Control

## Shared floating overlay chrome for any workstation scene (single-record mode).
##
## Emits player taps upward as signals and exposes methods for the workstation to switch
## states. Keeps NoticeToast outside Screen so refusal notices still show when closed.

signal close_pressed
signal verdict_pressed(verdict: VerdictState.Verdict)
signal tear_pressed(workstation_id: StringName)
signal check_again_pressed

# Matches lost_and_found.gd so refusal toasts feel consistent across workstations.
const NOTICE_SEC := 2.5
const NOTICE_FADE_SEC := 0.2
const CORRECT_MESSAGE := "Correct!"
const VOTED_OUT_MESSAGE := "You're voted out, so this doesn't count."
const STAMP_BY_VERDICT: Dictionary[VerdictState.Verdict, String] = {
	VerdictState.Verdict.SHARE: "SHARED",
	VerdictState.Verdict.REPORT: "REPORTED",
	VerdictState.Verdict.UNDECIDED: "UNDECIDED",
}

@export var correct_undecided_message := "Correct! There isn't enough evidence to know."
@export var wrong_message := "Not quite. You can't change your answer."
## Shows the blue editor placement box at runtime when testing layouts.
@export var show_record_guide := false

var _current_workstation_id: StringName
var _tears_left := 2
var _is_brownout := false
var _notice_tween: Tween
var _exit_tween: Tween

@onready var _screen: Control = %Screen
@onready var _frame: Control = %SafeFrame
@onready var _place_name: Control = %PlaceName
@onready var _result_panel: Control = %Card
@onready var _brownout_card: Control = %BrownoutCard
@onready var _backdrop: ColorRect = %Backdrop
@onready var _backdrop_texture: TextureRect = %BackdropTexture
@onready var _place_icon: TextureRect = %PlaceIcon
@onready var _place_name_label: Label = %PlaceNameLabel
@onready var _close_button: Button = %CloseButton
@onready var _post_drawer: PostDrawer = %PostDrawer
@onready var _record_slot: RecordSlot = %RecordSlot
@onready var _record_area_guide: Control = %RecordAreaGuide
@onready var _action_layer: Control = %ActionLayer
@onready var _tear_button: Button = %TearButton
@onready var _check_again_button: Button = %CheckAgainButton
@onready var _verdict_bar: VerdictBar = %VerdictBar
@onready var _result_card: Control = %ResultCard
@onready var _result_stamp_label: Label = %ResultStampLabel
@onready var _result_message_label: Label = %ResultMessageLabel
@onready var _brownout_overlay: Control = %BrownoutOverlay
@onready var _back_to_town_button: Button = %BackToTownButton
@onready var _notice_toast: PanelContainer = %NoticeToast
@onready var _notice_label: Label = %NoticeLabel


func _ready() -> void:
	for button: Button in [_close_button, _back_to_town_button, _tear_button, _check_again_button]:
		button.button_down.connect(UiMotion.press_button.bind(button))
	_close_button.pressed.connect(close_pressed.emit)
	_back_to_town_button.pressed.connect(close_pressed.emit)
	_verdict_bar.verdict_pressed.connect(verdict_pressed.emit)
	_tear_button.pressed.connect(_on_tear_pressed)
	_check_again_button.pressed.connect(check_again_pressed.emit)
	_screen.visible = false
	_record_area_guide.visible = show_record_guide
	_brownout_overlay.visible = false
	_result_card.visible = false
	_notice_toast.visible = false


func open(place_name: String, icon: Texture2D = null, backdrop: Texture2D = null) -> void:
	_enter_screen()
	_place_name_label.text = place_name
	_place_icon.texture = icon
	_place_icon.visible = icon != null
	set_backdrop(backdrop)
	_result_card.visible = false
	_update_brownout_ui()


## Shows a full-bleed workstation background behind Close, PlaceName, PostDrawer, and RecordSlot.
func set_backdrop(texture: Texture2D) -> void:
	_backdrop_texture.texture = texture
	_backdrop_texture.visible = texture != null
	_backdrop.visible = texture == null


func show_post(post: FeedPost) -> void:
	_post_drawer.show_post(post)


func show_record(workstation_id: StringName, view: Control) -> void:
	_current_workstation_id = workstation_id
	_enter_screen()
	_post_drawer.visible = true
	_action_layer.visible = true
	_result_card.visible = false
	_record_slot.show_record(view)
	_verdict_bar.set_enabled(true)
	_show_tear_action()
	_update_brownout_ui()


func show_nothing() -> void:
	_enter_screen()
	_post_drawer.visible = true
	_action_layer.visible = true
	_result_card.visible = false
	_record_slot.show_nothing()
	_verdict_bar.set_enabled(false)
	_hide_tear_action()
	_update_brownout_ui()


func show_torn(
	workstation_id: StringName, message: String = "", can_check_again: bool = true
) -> void:
	_current_workstation_id = workstation_id
	_enter_screen()
	_post_drawer.visible = true
	_action_layer.visible = true
	_result_card.visible = false
	_record_slot.show_torn(message)
	_verdict_bar.set_enabled(false)
	if can_check_again:
		_tear_button.visible = false
		_check_again_button.visible = true
	else:
		_hide_tear_action()
	_update_brownout_ui()


func show_verdict_result(
	verdict: VerdictState.Verdict, is_correct: bool, is_voted_out: bool
) -> void:
	_enter_screen()
	_action_layer.visible = false
	_result_card.visible = true
	UiMotion.fold_in(_result_panel)
	_result_stamp_label.text = STAMP_BY_VERDICT[verdict]
	var message := wrong_message
	if is_correct:
		var is_undecided := verdict == VerdictState.Verdict.UNDECIDED
		message = correct_undecided_message if is_undecided else CORRECT_MESSAGE
	_result_message_label.text = (
		"%s\n%s" % [message, VOTED_OUT_MESSAGE] if is_voted_out else message
	)


func show_tear_feedback(message: String) -> void:
	_record_slot.set_torn_message(message)


## Power changes only affect a screen the player is still using.
func show_brownout(is_closed: bool) -> void:
	if not is_screen_open():
		return
	if is_closed and not _is_brownout:
		UiMotion.fold_in(_brownout_card)
	_is_brownout = is_closed
	_update_brownout_ui()


func show_notice(message: String, auto_hide: bool = true) -> void:
	_notice_label.text = message
	_notice_toast.visible = true
	_notice_toast.modulate.a = 1.0
	if _notice_tween != null:
		_notice_tween.kill()
	if not auto_hide:
		return
	_notice_tween = create_tween()
	_notice_tween.tween_interval(NOTICE_SEC)
	_notice_tween.tween_property(_notice_toast, ^"modulate:a", 0.0, NOTICE_FADE_SEC)
	_notice_tween.tween_callback(_notice_toast.hide)


func set_tears_left(count: int) -> void:
	_tears_left = maxi(count, 0)
	if _tear_button.visible:
		_tear_button.disabled = _tears_left <= 0
		_tear_button.text = "Tear · %d" % _tears_left


## Screen stays in front of town and absorbs taps until the panels have left.
func close_animated() -> void:
	if not is_screen_open():
		return
	_brownout_overlay.hide()
	_exit_tween = UiMotion.fold_out(_frame)
	_exit_tween.finished.connect(_clear_screen)


## Forced changes such as starting a minigame need the screen gone immediately.
func close() -> void:
	if _exit_tween != null:
		_exit_tween.custom_step(UiMotion.FINISH_SEC)
	else:
		_clear_screen()


func is_screen_open() -> bool:
	return _screen.visible and _exit_tween == null


func _enter_screen() -> void:
	if is_screen_open():
		return
	if _exit_tween != null:
		close()
	_screen.show()
	_frame.show()
	UiMotion.fold_in(_place_name, [_record_slot, _action_layer])


func _clear_screen() -> void:
	_exit_tween = null
	_screen.visible = false
	_record_area_guide.visible = show_record_guide
	_brownout_overlay.visible = false
	_result_card.visible = false
	set_backdrop(null)
	_post_drawer.clear()
	_record_slot.clear()
	_is_brownout = false


func _on_tear_pressed() -> void:
	tear_pressed.emit(_current_workstation_id)


func _show_tear_action() -> void:
	_tear_button.visible = true
	_check_again_button.visible = false
	_tear_button.disabled = _tears_left <= 0
	_tear_button.text = "Tear · %d" % _tears_left


func _hide_tear_action() -> void:
	_tear_button.visible = false
	_check_again_button.visible = false


func _update_brownout_ui() -> void:
	_brownout_overlay.visible = _is_brownout
	# Hide Close during brownout so Back to Town is the single clear exit.
	_close_button.visible = not _is_brownout
