# gdlint: disable=max-public-methods
extends GdUnitTestSuite

## Tests that requests from a physical workstation reach the shared one, and replies come back.

const PLAYER_ID := &"player_ana"
const POST_ID := &"post_1"
const PISONET_EAST := &"pisonet_east"
const PRINT_SHOP := &"print_shop"
const BOX_A := &"box_a"
# Where _record_accepted_verdicts() puts is_counted.
const IS_COUNTED_INDEX := 5

var _state: WorkstationState
var _sync: WorkstationSync
var _pisonet_east: TestWorkstation
var _print_shop: TestWorkstation
var _role: RoleRules.Role
var _is_voted_out: bool
var _genuine_records: Array[WorkstationRecordResource]


func before_test() -> void:
	var post := PostResource.new()
	post.id = POST_ID
	post.factuality = PostResource.Factuality.FALSE
	_state = WorkstationState.new([post])
	_state.register_workstation(PISONET_EAST, _create_resource(&"pisonet"))
	var print_shop := _create_resource(PRINT_SHOP)
	print_shop.power_behavior = WorkstationResource.PowerBehavior.REQUIRES_POWER
	_state.register_workstation(PRINT_SHOP, print_shop)
	_sync = auto_free(WorkstationSync.new())
	add_child(_sync)
	_role = RoleRules.Role.CITIZEN
	_is_voted_out = false
	_genuine_records = []
	_sync.setup_host(
		_state,
		func(_player_id: StringName) -> RoleRules.Role: return _role,
		func(_player_id: StringName) -> bool: return _is_voted_out,
		[BOX_A],
		_find_records,
		func(_peer: int) -> StringName: return PLAYER_ID
	)
	_pisonet_east = _add_workstation(PISONET_EAST)
	_print_shop = _add_workstation(PRINT_SHOP)


func test_request_check_opens_the_workstation_the_player_is_at() -> void:
	_pisonet_east.request_check(POST_ID)

	assert_int(_pisonet_east.opened_count).is_equal(1)
	assert_that(_state.get_workstation_id_used_by(PLAYER_ID)).is_equal(&"pisonet")


func test_request_check_unknown_post_shows_refusal() -> void:
	_pisonet_east.request_check(&"unknown")

	assert_int(_pisonet_east.opened_count).is_equal(0)
	assert_int(_pisonet_east.refused_count).is_equal(1)


func test_reply_uncovers_the_screen_after_the_workstation_has_opened() -> void:
	_pisonet_east.request_check(POST_ID)

	assert_int(_pisonet_east.opened_count_when_uncovered).is_equal(1)


func test_refusal_uncovers_the_screen() -> void:
	_pisonet_east.request_check(&"unknown")

	assert_int(_pisonet_east.opened_count_when_uncovered).is_equal(0)


func test_request_complete_minigame_without_a_record_shows_nothing_here() -> void:
	_pisonet_east.request_check(POST_ID)

	_pisonet_east.finish_activity()

	assert_dict(_pisonet_east.shown_investigation).is_equal(
		{"post_id": POST_ID, "phase": WorkstationInvestigation.Phase.NOTHING, "record": {}}
	)


func test_request_complete_minigame_with_a_record_sends_only_its_public_fields() -> void:
	var record := TestRecord.new()
	record.id = &"record_1"
	record.title = "Old photo"
	record.related_post_ids = [POST_ID]
	_state.get_record_state().plant_fake(&"pisonet", POST_ID, record)
	_pisonet_east.request_check(POST_ID)

	_pisonet_east.finish_activity()

	(
		assert_dict(_pisonet_east.shown_investigation)
		. is_equal(
			{
				"post_id": POST_ID,
				"phase": WorkstationInvestigation.Phase.RECORD_REVEALED,
				"record":
				{"id": &"record_1", "workstation_id": &"", "title": "Old photo", "body": ""},
			}
		)
	)


func test_request_complete_minigame_shows_a_genuine_record_of_this_workstation() -> void:
	var record := TestRecord.new()
	record.id = &"pisonet_001"
	record.workstation_id = &"pisonet"
	record.related_post_ids = [POST_ID]
	_genuine_records = [record]
	_pisonet_east.request_check(POST_ID)

	_pisonet_east.finish_activity()

	assert_that(_pisonet_east.shown_investigation["record"]["id"]).is_equal(&"pisonet_001")


func test_request_check_after_a_record_appears_replaces_nothing_here() -> void:
	_pisonet_east.request_check(POST_ID)
	_pisonet_east.finish_activity()
	var record := TestRecord.new()
	record.workstation_id = &"pisonet"
	record.related_post_ids = [POST_ID]
	_genuine_records = [record]

	_pisonet_east.request_check(POST_ID)

	assert_that(_get_phase()).is_equal(WorkstationInvestigation.Phase.MINIGAME)


func test_request_complete_minigame_keeps_the_investigation() -> void:
	_pisonet_east.request_check(POST_ID)

	_pisonet_east.finish_activity()

	assert_that(_state.get_workstation_id_used_by(PLAYER_ID)).is_equal(&"pisonet")


func test_request_check_after_finishing_shows_the_saved_result() -> void:
	_pisonet_east.request_check(POST_ID)
	_pisonet_east.finish_activity()

	_pisonet_east.request_check(POST_ID)

	assert_int(_pisonet_east.opened_count).is_equal(1)
	assert_int(_pisonet_east.shown_count).is_equal(2)


func test_request_complete_minigame_at_another_workstation_keeps_the_check() -> void:
	_pisonet_east.request_check(POST_ID)

	_print_shop.finish_activity()

	assert_that(_state.get_workstation_id_used_by(PLAYER_ID)).is_equal(&"pisonet")


func test_request_cancel_during_minigame_drops_the_investigation() -> void:
	_pisonet_east.request_check(POST_ID)

	_pisonet_east.cancel_check()

	assert_that(_state.get_workstation_id_used_by(PLAYER_ID)).is_equal(&"")
	assert_int(_pisonet_east.closed_count).is_equal(1)


func test_request_cancel_after_finishing_keeps_the_result() -> void:
	_pisonet_east.request_check(POST_ID)
	_pisonet_east.finish_activity()

	_pisonet_east.cancel_check()

	assert_int(_pisonet_east.closed_count).is_equal(1)
	assert_int(_state.get_investigation(PLAYER_ID).current_phase).is_equal(
		WorkstationInvestigation.Phase.NOTHING
	)


func test_request_check_after_closing_a_result_shows_it_again() -> void:
	_pisonet_east.request_check(POST_ID)
	_pisonet_east.finish_activity()
	_pisonet_east.cancel_check()

	_pisonet_east.request_check(POST_ID)

	assert_int(_pisonet_east.opened_count).is_equal(1)
	assert_int(_pisonet_east.shown_count).is_equal(2)


func test_request_cancel_at_another_workstation_keeps_the_check() -> void:
	_pisonet_east.request_check(POST_ID)

	_print_shop.cancel_check()

	assert_that(_state.get_workstation_id_used_by(PLAYER_ID)).is_equal(&"pisonet")


func test_request_verdict_on_a_record_sends_it_to_the_verdict_system() -> void:
	var accepted: Array[Array] = _record_accepted_verdicts()
	_reveal_record_at_pisonet()

	_pisonet_east.give_verdict(VerdictState.Verdict.REPORT)

	assert_array(accepted).is_equal(
		[[PLAYER_ID, &"pisonet", _state.get_post(POST_ID), VerdictState.Verdict.REPORT, true, true]]
	)


func test_request_verdict_correct_tells_the_player() -> void:
	_reveal_record_at_pisonet()

	_pisonet_east.give_verdict(VerdictState.Verdict.REPORT)

	assert_array(_pisonet_east.verdict_results).is_equal(
		[[VerdictState.Verdict.REPORT, true, false]]
	)
	assert_int(_pisonet_east.closed_count).is_equal(0)


func test_request_verdict_wrong_tells_the_player_and_the_host() -> void:
	var accepted: Array[Array] = _record_accepted_verdicts()
	_reveal_record_at_pisonet()

	_pisonet_east.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(_pisonet_east.verdict_results).is_equal(
		[[VerdictState.Verdict.SHARE, false, false]]
	)
	assert_array(accepted).is_equal(
		[[PLAYER_ID, &"pisonet", _state.get_post(POST_ID), VerdictState.Verdict.SHARE, false, true]]
	)


func test_request_verdict_voted_out_is_not_counted_and_says_so() -> void:
	_is_voted_out = true
	var accepted: Array[Array] = _record_accepted_verdicts()
	_reveal_record_at_pisonet()

	_pisonet_east.give_verdict(VerdictState.Verdict.REPORT)

	assert_array(_pisonet_east.verdict_results).is_equal(
		[[VerdictState.Verdict.REPORT, true, true]]
	)
	assert_bool(accepted[0][IS_COUNTED_INDEX]).is_false()


func test_request_verdict_peddler_is_not_counted_but_sees_what_a_citizen_sees() -> void:
	_role = RoleRules.Role.PEDDLER
	var accepted: Array[Array] = _record_accepted_verdicts()
	_reveal_record_at_pisonet()

	_pisonet_east.give_verdict(VerdictState.Verdict.REPORT)

	assert_array(_pisonet_east.verdict_results).is_equal(
		[[VerdictState.Verdict.REPORT, true, false]]
	)
	assert_bool(accepted[0][IS_COUNTED_INDEX]).is_false()


func test_request_verdict_closes_the_post_for_the_player() -> void:
	_reveal_record_at_pisonet()

	_pisonet_east.give_verdict(VerdictState.Verdict.SHARE)
	_pisonet_east.request_check(POST_ID)

	assert_int(_pisonet_east.refused_count).is_equal(1)


func test_request_verdict_twice_counts_once() -> void:
	var accepted: Array[Array] = _record_accepted_verdicts()
	_reveal_record_at_pisonet()

	_pisonet_east.give_verdict(VerdictState.Verdict.SHARE)
	_pisonet_east.give_verdict(VerdictState.Verdict.REPORT)

	assert_int(accepted.size()).is_equal(1)


func test_request_verdict_without_a_record_says_why() -> void:
	var accepted: Array[Array] = _record_accepted_verdicts()
	_pisonet_east.request_check(POST_ID)
	_pisonet_east.finish_activity()

	_pisonet_east.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(accepted).is_empty()
	assert_str(_pisonet_east.refusal_message).is_equal(
		VerdictRefusal.MESSAGES[VerdictRefusal.Reason.NO_RECORD]
	)


func test_request_verdict_without_power_says_why_and_keeps_the_record_open() -> void:
	_reveal_record_at_print_shop()
	_state.get_brownout_state().start(BOX_A)

	_print_shop.give_verdict(VerdictState.Verdict.SHARE)

	assert_str(_print_shop.refusal_message).is_equal(WorkstationRefusal.UNPOWERED_MESSAGE)
	assert_int(_print_shop.closed_count).is_equal(0)
	assert_int(_get_phase()).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)


func test_actions_on_a_check_the_host_no_longer_has_close_the_workstation() -> void:
	_reveal_record_at_pisonet()
	_state.end_activity_check(PLAYER_ID)

	_pisonet_east.give_verdict(VerdictState.Verdict.SHARE)
	_pisonet_east.request_tear()
	_pisonet_east.finish_activity()

	assert_int(_pisonet_east.closed_count).is_equal(3)


func test_request_verdict_at_another_workstation_is_ignored() -> void:
	var accepted: Array[Array] = _record_accepted_verdicts()
	_reveal_record_at_pisonet()

	_print_shop.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(accepted).is_empty()


func test_request_verdict_unknown_answer_is_ignored() -> void:
	var accepted: Array[Array] = _record_accepted_verdicts()
	_reveal_record_at_pisonet()

	_sync.request_verdict.rpc_id(1, PISONET_EAST, 99)

	assert_array(accepted).is_empty()


func test_request_check_at_another_workstation_closes_the_old_one() -> void:
	_pisonet_east.request_check(POST_ID)

	_print_shop.request_check(POST_ID)

	assert_int(_pisonet_east.closed_count).is_equal(1)
	assert_int(_print_shop.closed_count).is_equal(0)


func test_request_tear_shows_the_record_is_gone() -> void:
	_reveal_record_at_pisonet()

	_pisonet_east.request_tear()

	assert_dict(_pisonet_east.shown_investigation).is_equal(
		{"post_id": POST_ID, "phase": WorkstationInvestigation.Phase.RECORD_TORN, "record": {}}
	)


func test_request_tear_tells_the_host_whether_it_was_fake() -> void:
	var torn: Array[Array] = []
	_sync.record_torn.connect(
		func(
			player_id: StringName, workstation_id: StringName, post: PostResource, was_fake: bool
		) -> void:
			torn.append([player_id, workstation_id, post, was_fake])
	)
	_reveal_record_at_pisonet()

	_pisonet_east.request_tear()

	assert_array(torn).is_equal([[PLAYER_ID, &"pisonet", _state.get_post(POST_ID), true]])


func test_request_tear_unknown_role_says_why_and_keeps_the_record() -> void:
	_role = RoleRules.Role.NONE
	_reveal_record_at_pisonet()

	_pisonet_east.request_tear()

	assert_int(_get_phase()).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)
	assert_str(_pisonet_east.refusal_message).is_equal(
		TearRefusal.MESSAGES[TearRefusal.Reason.NOT_ALLOWED]
	)


func test_request_tear_without_power_says_why_and_keeps_the_record() -> void:
	_reveal_record_at_print_shop()
	_state.get_brownout_state().start(BOX_A)

	_print_shop.request_tear()

	assert_int(_get_phase()).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)
	assert_str(_print_shop.refusal_message).is_equal(WorkstationRefusal.UNPOWERED_MESSAGE)


func test_request_brownout_as_peddler_cuts_power_and_stops_minigames() -> void:
	_role = RoleRules.Role.PEDDLER
	_print_shop.request_check(POST_ID)

	_sync.request_brownout.rpc_id(1, BOX_A)

	assert_bool(_sync.is_power_out).is_true()
	assert_int(_print_shop.closed_count).is_equal(1)
	assert_object(_state.get_investigation(PLAYER_ID)).is_null()


func test_request_brownout_keeps_minigames_that_need_no_power() -> void:
	_role = RoleRules.Role.PEDDLER
	_pisonet_east.request_check(POST_ID)

	_sync.request_brownout.rpc_id(1, BOX_A)

	assert_int(_pisonet_east.closed_count).is_equal(0)
	assert_int(_get_phase()).is_equal(WorkstationInvestigation.Phase.MINIGAME)


func test_request_brownout_as_citizen_is_ignored() -> void:
	_sync.request_brownout.rpc_id(1, BOX_A)

	assert_bool(_sync.is_power_out).is_false()


func test_request_brownout_unknown_box_is_ignored() -> void:
	_role = RoleRules.Role.PEDDLER

	_sync.request_brownout.rpc_id(1, &"made_up_box")

	assert_bool(_state.get_brownout_state().is_active()).is_false()


func test_request_restore_power_as_citizen_restores_power() -> void:
	_state.get_brownout_state().start(BOX_A)

	_sync.request_restore_power.rpc_id(1, BOX_A)

	assert_bool(_state.get_brownout_state().is_active()).is_false()


func test_request_restore_power_as_peddler_restores_power() -> void:
	_role = RoleRules.Role.PEDDLER
	_sync.request_brownout.rpc_id(1, BOX_A)
	assert_bool(_sync.is_power_out).is_true()

	_sync.request_restore_power.rpc_id(1, BOX_A)

	assert_bool(_sync.is_power_out).is_false()


func test_brownout_cooldown_stops_during_a_meeting() -> void:
	_state.get_brownout_state().start(BOX_A)
	_state.get_brownout_state().restore(BOX_A)

	_sync.set_meeting_active(true)
	_sync._process(BrownoutState.COOLDOWN_SECONDS)
	assert_bool(_state.get_brownout_state().start(BOX_A)).is_false()

	_sync.set_meeting_active(false)
	_sync._process(BrownoutState.COOLDOWN_SECONDS)
	assert_bool(_state.get_brownout_state().start(BOX_A)).is_true()


func test_set_meeting_active_drops_the_minigame_and_closes_the_workstation() -> void:
	_pisonet_east.request_check(POST_ID)

	_sync.set_meeting_active(true)

	assert_int(_pisonet_east.closed_count).is_equal(1)
	assert_object(_state.get_investigation(PLAYER_ID)).is_null()


func test_request_verdict_during_a_meeting_keeps_the_record_for_later() -> void:
	var accepted: Array[Array] = _record_accepted_verdicts()
	_reveal_record_at_pisonet()
	_sync.set_meeting_active(true)

	_pisonet_east.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(accepted).is_empty()
	assert_int(_get_phase()).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)


func test_set_meeting_active_false_restores_torn_records() -> void:
	_state.get_record_state().mark_torn(&"record_1")

	_sync.set_meeting_active(true)
	assert_bool(_state.get_record_state().is_torn(&"record_1")).is_true()

	_sync.set_meeting_active(false)
	assert_bool(_state.get_record_state().is_torn(&"record_1")).is_false()


func test_release_missing_players_dropped_player_keeps_a_finished_result() -> void:
	_reveal_record_at_pisonet()

	_sync.release_missing_players(_create_lobby(PlayerInfo.ConnectionState.RECONNECTING))

	assert_int(_get_phase()).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)


func test_release_missing_players_dropped_player_loses_a_minigame() -> void:
	_pisonet_east.request_check(POST_ID)

	_sync.release_missing_players(_create_lobby(PlayerInfo.ConnectionState.RECONNECTING))

	assert_object(_state.get_investigation(PLAYER_ID)).is_null()


func test_release_missing_players_out_player_loses_everything() -> void:
	_reveal_record_at_pisonet()

	_sync.release_missing_players(_create_lobby(PlayerInfo.ConnectionState.OUT))

	assert_object(_state.get_investigation(PLAYER_ID)).is_null()


func _find_records(
	workstation_id: StringName, post: PostResource
) -> Array[WorkstationRecordResource]:
	return _genuine_records.filter(
		func(record: WorkstationRecordResource) -> bool:
			return record.workstation_id == workstation_id and record.is_about(post)
	)


func _get_phase() -> WorkstationInvestigation.Phase:
	return _state.get_investigation(PLAYER_ID).current_phase


func _create_lobby(connection_state: PlayerInfo.ConnectionState) -> LobbyState:
	var lobby := LobbyState.new()
	lobby.players.append(PlayerInfo.new(PLAYER_ID, "Ana", false, &"", connection_state))
	return lobby


## Collects every verdict the sync passes on, as
## [player_id, workstation_id, post, verdict, is_correct, is_counted].
func _record_accepted_verdicts() -> Array[Array]:
	var accepted: Array[Array] = []
	_sync.verdict_accepted.connect(
		func(
			player_id: StringName,
			workstation_id: StringName,
			post: PostResource,
			verdict: VerdictState.Verdict,
			is_correct: bool,
			is_counted: bool
		) -> void:
			accepted.append([player_id, workstation_id, post, verdict, is_correct, is_counted])
	)
	return accepted


func _reveal_record_at_pisonet() -> void:
	_state.get_record_state().plant_fake(&"pisonet", POST_ID, TestRecord.new())
	_pisonet_east.request_check(POST_ID)
	_pisonet_east.finish_activity()


func _reveal_record_at_print_shop() -> void:
	_state.get_record_state().plant_fake(PRINT_SHOP, POST_ID, TestRecord.new())
	_print_shop.request_check(POST_ID)
	_print_shop.finish_activity()


func _create_resource(workstation_id: StringName) -> WorkstationResource:
	var resource := WorkstationResource.new()
	resource.workstation_id = workstation_id
	return resource


func _add_workstation(physical_id: StringName) -> TestWorkstation:
	var workstation: TestWorkstation = auto_free(TestWorkstation.new())
	workstation.physical_id = physical_id
	_sync.register_workstation(workstation)
	return workstation


class TestWorkstation:
	extends Workstation

	var opened_count: int = 0
	var closed_count: int = 0
	var refused_count: int = 0
	var shown_count: int = 0
	var shown_investigation: Dictionary = {}
	# Each one is [verdict, is_correct, is_voted_out].
	var verdict_results: Array[Array] = []
	var refusal_message: String = ""
	# -1 until the first uncover_screen() call.
	var opened_count_when_uncovered: int = -1

	func uncover_screen() -> void:
		opened_count_when_uncovered = opened_count

	func open_activity(_post_label: String) -> void:
		opened_count += 1

	func show_investigation(investigation_dict: Dictionary) -> void:
		shown_count += 1
		shown_investigation = investigation_dict

	func show_verdict_result(
		verdict: VerdictState.Verdict, is_correct: bool, is_voted_out: bool
	) -> void:
		verdict_results.append([verdict, is_correct, is_voted_out])

	func close_activity() -> void:
		closed_count += 1

	func show_refusal(message: String) -> void:
		refused_count += 1
		refusal_message = message


class TestRecord:
	extends WorkstationRecordResource
