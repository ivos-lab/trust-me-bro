class_name FarmDebug
extends Node2D

## Standalone debug harness to preview every WorkstationShell state using Farm.
##
## Uses real FarmRecordResource instances converted via to_public_dict() and a public FeedPost.

var _is_brownout := false
var _sample_post: FeedPost
var _genuine_record: FarmRecordResource
var _fake_record: FarmRecordResource

@onready var _farm: Farm = %Farm
@onready var _post_list: PostList = _farm.get_node("%PostList")
@onready var _shell: WorkstationShell = _farm.get_node("%WorkstationShell")
@onready var _post_list_button: Button = %PostListButton
@onready var _record_button: Button = %RecordButton
@onready var _fake_button: Button = %FakeButton
@onready var _nothing_button: Button = %NothingButton
@onready var _torn_fake_button: Button = %TornFakeButton
@onready var _torn_real_button: Button = %TornRealButton
@onready var _brownout_button: Button = %BrownoutButton
@onready var _verdict_button: Button = %VerdictButton
@onready var _refusal_button: Button = %RefusalButton
@onready var _close_button: Button = %CloseDebugButton
@onready var _minigame_button: Button = %MinigameButton


func _ready() -> void:
	_seed_sample_data()
	_post_list.animate_exit = true
	_farm.set_post_options([_sample_post.to_post_option(true)])
	_post_list_button.pressed.connect(_on_post_list_pressed)
	_record_button.pressed.connect(_show_sample_record.bind(_genuine_record))
	_fake_button.pressed.connect(_show_sample_record.bind(_fake_record))
	_nothing_button.pressed.connect(_show_phase.bind(WorkstationInvestigation.Phase.NOTHING))
	_torn_fake_button.pressed.connect(_on_torn_fake_pressed)
	_torn_real_button.pressed.connect(_on_torn_real_pressed)
	_brownout_button.pressed.connect(_on_brownout_pressed)
	_verdict_button.pressed.connect(_on_verdict_pressed)
	_refusal_button.pressed.connect(_on_refusal_pressed)
	_close_button.pressed.connect(_on_close_pressed)
	_farm.check_requested.connect(_on_check_requested)
	_farm.check_cancelled.connect(_on_check_cancelled)
	_farm.verdict_given.connect(_on_verdict_given)
	_farm.tear_requested.connect(_on_tear_requested)
	_farm.activity_finished.connect(_on_activity_finished)
	_minigame_button.pressed.connect(_on_minigame_pressed)
	_on_post_list_pressed()


func _seed_sample_data() -> void:
	_sample_post = FeedPost.new(
		&"post_001",
		"Pulo Verde Bulletin",
		"No classes tomorrow at Pulo Verde High — official notice posted at the gate.",
		"2 hours ago",
		1309,
		0.0,
		274
	)

	_genuine_record = FarmRecordResource.new()
	_genuine_record.id = &"farm_001"
	_genuine_record.workstation_id = &"farm"
	_genuine_record.title = "Morning gate check"
	_genuine_record.speaker_name = "Mang Kiko · Carabao"
	_genuine_record.account_kind = "Eyewitness"
	_genuine_record.body = (
		'"I walked past the school gate at 6 AM. ' + 'Classes are still on schedule tomorrow."'
	)
	_genuine_record.related_post_ids = [&"post_001"]

	_fake_record = FarmRecordResource.new()
	_fake_record.id = &"farm_002"
	_fake_record.workstation_id = &"farm"
	_fake_record.title = "Word from the road"
	_fake_record.speaker_name = "Mang Kiko · Carabao"
	_fake_record.account_kind = "Eyewitness"
	_fake_record.body = (
		"\"My cousin's neighbor heard someone on a tricycle " + 'say classes are cancelled."'
	)
	_fake_record.related_post_ids = [&"post_001"]


func _on_post_list_pressed() -> void:
	_is_brownout = false
	_shell.show_brownout(false)
	_farm.close_activity()
	_farm.open_post_list()


func _show_sample_record(record: FarmRecordResource) -> void:
	_post_list.close()
	_is_brownout = false
	_shell.show_brownout(false)
	_shell.set_tears_left(2)
	(
		_farm
		. show_investigation(
			{
				"post_id": _sample_post.id,
				"phase": WorkstationInvestigation.Phase.RECORD_REVEALED,
				"record": record.to_public_dict(),
			}
		)
	)


func _on_minigame_pressed() -> void:
	_post_list.close()
	_start_minigame()


func _start_minigame() -> void:
	_is_brownout = false
	_shell.show_brownout(false)
	_farm.open_activity(_sample_post.text)


func _on_activity_finished(_physical_id: StringName) -> void:
	_show_sample_record(_genuine_record)


func _show_phase(phase: WorkstationInvestigation.Phase) -> void:
	_post_list.close()
	_is_brownout = false
	_shell.show_brownout(false)
	(
		_farm
		. show_investigation(
			{
				"post_id": _sample_post.id,
				"phase": phase,
				"record": {},
			}
		)
	)


func _on_torn_fake_pressed() -> void:
	_show_phase(WorkstationInvestigation.Phase.RECORD_TORN)
	_farm.show_tear_feedback("It was fake! You earned a Trace Card. Tear refunded.")


func _on_torn_real_pressed() -> void:
	_show_phase(WorkstationInvestigation.Phase.RECORD_TORN)
	_shell.set_tears_left(1)
	_farm.show_tear_feedback("It was genuine. 1 tear spent. Restores after the next meeting.")


func _on_brownout_pressed() -> void:
	_post_list.close()
	_is_brownout = not _is_brownout
	# Calls shell directly because Farm itself stays open during brownouts.
	_shell.show_brownout(_is_brownout)


func _on_verdict_pressed() -> void:
	_post_list.close()
	_is_brownout = false
	_shell.show_brownout(false)
	_farm.show_verdict_result(VerdictState.Verdict.REPORT, true, false)


func _on_refusal_pressed() -> void:
	_farm.show_refusal("You already answered this post.")


func _on_close_pressed() -> void:
	_post_list.close()
	_is_brownout = false
	_shell.show_brownout(false)
	_farm.close_activity()


func _on_check_requested(_physical_id: StringName, _post_id: StringName) -> void:
	# Check again after a tear stays in the current investigation.
	if _shell.is_screen_open():
		_show_sample_record(_genuine_record)
	else:
		_start_minigame()


func _on_check_cancelled(_physical_id: StringName) -> void:
	_on_close_pressed()


func _on_verdict_given(_physical_id: StringName, verdict: VerdictState.Verdict) -> void:
	_farm.show_verdict_result(verdict, verdict == VerdictState.Verdict.REPORT, false)


func _on_tear_requested(_physical_id: StringName) -> void:
	_on_torn_fake_pressed()
