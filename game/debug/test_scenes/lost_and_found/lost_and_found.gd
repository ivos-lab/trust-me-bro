class_name LostAndFound
extends Workstation

## A made-up workstation for development, and an example of how to extend Workstation.
##
## This script decides what the screen shows. The AnimationTree decides how it moves: each step of
## a check is one state of its state machine, so two steps never animate at once.

const STATE_CLOSED := &"closed"
const STATE_MINIGAME := &"minigame"
const STATE_RECORD := &"record"
const STATE_NOTHING := &"nothing"
const STATE_TORN := &"torn"
const STATE_ANSWERED := &"answered"

const STATE_BY_PHASE: Dictionary[WorkstationInvestigation.Phase, StringName] = {
	WorkstationInvestigation.Phase.MINIGAME: STATE_MINIGAME,
	WorkstationInvestigation.Phase.RECORD_REVEALED: STATE_RECORD,
	WorkstationInvestigation.Phase.NOTHING: STATE_NOTHING,
	WorkstationInvestigation.Phase.RECORD_TORN: STATE_TORN,
}
const MESSAGE_BY_STATE: Dictionary[StringName, String] = {
	STATE_RECORD: "Compare the record with the post. What do you think?",
	STATE_NOTHING: "Nothing here about this post. Try another workstation.",
	STATE_TORN: "This record was torn. Check again to look for another one.",
}
const STAMP_BY_VERDICT: Dictionary[VerdictState.Verdict, String] = {
	VerdictState.Verdict.SHARE: "SHARED",
	VerdictState.Verdict.REPORT: "REPORTED",
	VerdictState.Verdict.UNDECIDED: "UNDECIDED",
}
const CORRECT_MESSAGE := "Correct!"
const CORRECT_UNDECIDED_MESSAGE := "Correct! There isn't enough evidence to know."
const WRONG_MESSAGE := "Not quite. You can't change your answer."
const VOTED_OUT_MESSAGE := "You're voted out, so this doesn't count."
const NO_POWER_MESSAGE := "No power. You can only close this until the power is back."
const NOTICE_SEC := 2.5
const NOTICE_FADE_SEC := 0.2

var _post_id: StringName
var _shown_state := STATE_CLOSED
var _message := ""
var _is_power_out := false
var _notice_tween: Tween

@onready var _use_button: TextureButton = %UseButton
@onready var _station_animation: AnimationPlayer = %StationAnimation
@onready var _screen: Control = %Screen
@onready var _screen_tree: AnimationTree = %ScreenTree
@onready
var _screen_playback: AnimationNodeStateMachinePlayback = _screen_tree.get(&"parameters/playback")
@onready var _minigame: LostAndFoundMinigame = %Minigame
@onready var _minigame_post_label: Label = %MinigamePostLabel
@onready var _post_card: Control = %PostCard
@onready var _source_label: Label = %SourceLabel
@onready var _posted_at_label: Label = %PostedAtLabel
@onready var _post_text_label: Label = %PostTextLabel
@onready var _counts_label: Label = %CountsLabel
@onready var _record_card: LostAndFoundRecordCard = %RecordCard
@onready var _empty_tray: Control = %EmptyTray
@onready var _torn_record: Control = %TornRecord
@onready var _stamp: Control = %Stamp
@onready var _stamp_label: Label = %StampLabel
@onready var _message_label: Label = %MessageLabel
@onready var _verdict_bar: Control = %VerdictBar
@onready var _share_button: TextureButton = %ShareButton
@onready var _report_button: TextureButton = %ReportButton
@onready var _undecided_button: TextureButton = %UndecidedButton
@onready var _tear_button: TextureButton = %TearButton
@onready var _check_again_button: TextureButton = %CheckAgainButton
@onready var _close_button: TextureButton = %CloseButton
@onready var _notice: Control = %Notice
@onready var _notice_label: Label = %NoticeLabel


func _ready() -> void:
	_use_button.pressed.connect(_on_use_pressed)
	_minigame.completed.connect(finish_activity)
	_minigame.closed.connect(cancel_check)
	_close_button.pressed.connect(cancel_check)
	_share_button.pressed.connect(give_verdict.bind(VerdictState.Verdict.SHARE))
	_report_button.pressed.connect(give_verdict.bind(VerdictState.Verdict.REPORT))
	_undecided_button.pressed.connect(give_verdict.bind(VerdictState.Verdict.UNDECIDED))
	_tear_button.pressed.connect(request_tear)
	_check_again_button.pressed.connect(_on_check_again_pressed)
	_screen_tree.animation_finished.connect(_on_screen_animation_finished)
	_screen.visible = false
	_notice.visible = false
	_screen_tree.active = true
	_station_animation.play(&"powered")


# --- Replies from the host ---


func open_activity(post_label: String) -> void:
	_minigame_post_label.text = post_label
	_minigame.start()
	_show_state(STATE_MINIGAME)


func show_investigation(investigation_dict: Dictionary) -> void:
	_post_id = investigation_dict["post_id"]
	_show_post(_find_post(_post_id))
	var phase: WorkstationInvestigation.Phase = investigation_dict["phase"]
	if phase == WorkstationInvestigation.Phase.RECORD_REVEALED:
		_record_card.show_record(investigation_dict["record"])
	_show_state(STATE_BY_PHASE[phase])


func show_verdict_result(
	verdict: VerdictState.Verdict, is_correct: bool, is_voted_out: bool
) -> void:
	_stamp_label.text = STAMP_BY_VERDICT[verdict]
	_show_state(STATE_ANSWERED)
	_show_message(_get_result_message(verdict, is_correct, is_voted_out))


func close_activity() -> void:
	if not is_open():
		return
	_shown_state = STATE_CLOSED
	_screen_playback.travel(STATE_CLOSED)


func show_refusal(message: String) -> void:
	_notice_label.text = message
	_notice.visible = true
	_notice.modulate.a = 0.0
	if _notice_tween != null:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_property(_notice, ^"modulate:a", 1.0, NOTICE_FADE_SEC)
	_notice_tween.tween_interval(NOTICE_SEC)
	_notice_tween.tween_property(_notice, ^"modulate:a", 0.0, NOTICE_FADE_SEC)
	_notice_tween.tween_callback(_notice.hide)


# --- Passed in by the parent ---


func show_power(is_power_out: bool) -> void:
	if is_power_out == _is_power_out:
		return
	_is_power_out = is_power_out
	_station_animation.play(&"power_out" if is_power_out else &"powered")
	_update_controls()


## The tear system calls this on the phone of the player who tore the record.
func show_tear_feedback(message: String) -> void:
	_show_message(message)


func is_open() -> bool:
	return _shown_state != STATE_CLOSED


func get_shown_state() -> StringName:
	return _shown_state


# --- Screen ---


func _show_state(state: StringName) -> void:
	_shown_state = state
	_screen.visible = true
	_minigame.visible = state == STATE_MINIGAME
	_post_card.visible = state != STATE_MINIGAME
	_close_button.visible = state != STATE_MINIGAME
	_record_card.visible = state in [STATE_RECORD, STATE_ANSWERED]
	_empty_tray.visible = state == STATE_NOTHING
	_torn_record.visible = state == STATE_TORN
	_stamp.visible = state == STATE_ANSWERED
	_verdict_bar.visible = state == STATE_RECORD
	_tear_button.visible = state == STATE_RECORD
	_check_again_button.visible = state == STATE_TORN
	_show_message(MESSAGE_BY_STATE.get(state, ""))
	_screen_playback.travel(state)
	# Applies the first frame now, so nothing shows in its resting place before it slides in.
	_screen_tree.advance(0.0)


## Without power, only Close works.
func _update_controls() -> void:
	for button: TextureButton in [
		_share_button, _report_button, _undecided_button, _tear_button, _check_again_button
	]:
		button.disabled = _is_power_out
		button.modulate.a = 0.4 if _is_power_out else 1.0
	var is_blocked := _is_power_out and _shown_state in [STATE_RECORD, STATE_TORN]
	_message_label.text = NO_POWER_MESSAGE if is_blocked else _message


func _show_message(message: String) -> void:
	_message = message
	_update_controls()


## A wrong answer never says which answer was right.
func _get_result_message(
	verdict: VerdictState.Verdict, is_correct: bool, is_voted_out: bool
) -> String:
	var message := WRONG_MESSAGE
	if is_correct:
		var is_undecided := verdict == VerdictState.Verdict.UNDECIDED
		message = CORRECT_UNDECIDED_MESSAGE if is_undecided else CORRECT_MESSAGE
	return "%s\n%s" % [message, VOTED_OUT_MESSAGE] if is_voted_out else message


func _show_post(post: FeedPost) -> void:
	if post == null:
		return
	_source_label.text = post.source
	_posted_at_label.text = post.posted_at
	_post_text_label.text = post.text
	_counts_label.text = "%d likes   %d shares" % [post.likes, post.shares]


func _on_use_pressed() -> void:
	if _is_power_out:
		show_refusal(WorkstationRefusal.UNPOWERED_MESSAGE)
	else:
		open_post_list()


func _on_check_again_pressed() -> void:
	request_check(_post_id)


func _on_screen_animation_finished(animation_name: StringName) -> void:
	if animation_name == STATE_CLOSED and not is_open():
		_screen.visible = false
