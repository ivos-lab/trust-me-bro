# gdlint: disable=max-public-methods
extends GdUnitTestSuite

## Tests for who may do what at a workstation, and for which record a player gets.
## One behaviour per test means more test methods than gdlint's 20 public method limit.

const WORKSTATION_ID := &"print_shop"
const POST_ID := &"post_1"
const PLAYER_ID := &"player_ana"
const PICK_COUNT := 50


func test_start_activity_check_valid_request_saves_investigation() -> void:
	var state := _create_state()

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, WORKSTATION_ID, POST_ID, []
	)

	assert_object(refusal).is_null()
	assert_that(state.get_workstation_id_used_by(PLAYER_ID)).is_equal(WORKSTATION_ID)
	assert_that(state.get_investigation(PLAYER_ID).post.id).is_equal(POST_ID)


func test_start_activity_check_west_pisonet_saves_shared_workstation_id() -> void:
	var state := _create_state()

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, &"pisonet_west", POST_ID, []
	)

	assert_object(refusal).is_null()
	assert_that(state.get_workstation_id_used_by(PLAYER_ID)).is_equal(&"pisonet")


func test_start_activity_check_unknown_workstation_refuses_and_saves_nothing() -> void:
	var state := _create_state()

	var refusal := WorkstationRules.start_activity_check(state, PLAYER_ID, &"unknown", POST_ID, [])

	assert_object(refusal).is_not_null()
	if is_failure():
		return
	assert_int(refusal.reason).is_equal(CheckRefusal.Reason.WORKSTATION_UNKNOWN)
	assert_object(state.get_investigation(PLAYER_ID)).is_null()


func test_start_activity_check_missing_post_refuses_and_saves_nothing() -> void:
	var state := _create_state()

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, WORKSTATION_ID, &"unknown", []
	)

	assert_object(refusal).is_not_null()
	if is_failure():
		return
	assert_int(refusal.reason).is_equal(CheckRefusal.Reason.POST_MISSING)
	assert_object(state.get_investigation(PLAYER_ID)).is_null()


func test_start_activity_check_refused_keeps_current_investigation() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	var current_investigation := state.get_investigation(PLAYER_ID)

	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, &"unknown", [])

	assert_object(state.get_investigation(PLAYER_ID)).is_same(current_investigation)


func test_start_activity_check_brownout_refuses_workstation_that_needs_power() -> void:
	var state := _create_state()
	state.get_brownout_state().start(&"box_a")

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, WORKSTATION_ID, POST_ID, []
	)

	assert_object(refusal).is_not_null()
	if is_failure():
		return
	assert_int(refusal.reason).is_equal(CheckRefusal.Reason.WORKSTATION_UNPOWERED)
	assert_object(state.get_investigation(PLAYER_ID)).is_null()


func test_start_activity_check_brownout_allows_battery_powered_workstation() -> void:
	var state := _create_state()
	state.get_brownout_state().start(&"box_a")

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, &"pisonet_east", POST_ID, []
	)

	assert_object(refusal).is_null()


func test_start_activity_check_brownout_allows_unaffected_workstation() -> void:
	var state := _create_state()
	state.get_brownout_state().start(&"box_a")

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, &"barangay_hall", POST_ID, []
	)

	assert_object(refusal).is_null()


func test_start_activity_check_power_restored_allows_workstation_that_needs_power() -> void:
	var state := _create_state()
	state.get_brownout_state().start(&"box_a")
	state.get_brownout_state().restore(&"box_a")

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, WORKSTATION_ID, POST_ID, []
	)

	assert_object(refusal).is_null()


func test_start_activity_check_same_place_with_record_resumes() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [_create_record(&"record_a")])
	var investigation := state.get_investigation(PLAYER_ID)

	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	assert_object(state.get_investigation(PLAYER_ID)).is_same(investigation)


func test_start_activity_check_other_pisonet_resumes() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, &"pisonet_east", POST_ID, [])
	_finish_minigame(state, [_create_record(&"record_a")])
	var investigation := state.get_investigation(PLAYER_ID)

	WorkstationRules.start_activity_check(state, PLAYER_ID, &"pisonet_west", POST_ID, [])

	assert_object(state.get_investigation(PLAYER_ID)).is_same(investigation)


func test_start_activity_check_other_workstation_starts_over() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [_create_record(&"record_a")])

	WorkstationRules.start_activity_check(state, PLAYER_ID, &"barangay_hall", POST_ID, [])

	assert_that(state.get_workstation_id_used_by(PLAYER_ID)).is_equal(&"barangay_hall")
	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.MINIGAME)


func test_start_activity_check_brownout_refuses_resume_but_keeps_record() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [_create_record(&"record_a")])
	state.get_brownout_state().start(&"box_a")

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, WORKSTATION_ID, POST_ID, []
	)

	assert_object(refusal).is_not_null()
	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)


func test_start_activity_check_torn_record_starts_over() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [_create_record(&"record_a")])
	state.tear_record(PLAYER_ID)

	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.MINIGAME)


func test_start_activity_check_unfinished_minigame_starts_over() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	var investigation := state.get_investigation(PLAYER_ID)

	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	assert_object(state.get_investigation(PLAYER_ID)).is_not_same(investigation)


func test_start_activity_check_still_nothing_to_find_resumes() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [])

	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.NOTHING)


func test_start_activity_check_fake_planted_after_nothing_starts_over() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [])
	state.get_record_state().plant_fake(WORKSTATION_ID, POST_ID, _create_record(&"fake_a"))

	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.MINIGAME)


func test_start_activity_check_nothing_starts_over_only_once_record_is_restored() -> void:
	var state := _create_state()
	var record := _create_record(&"record_a")
	state.get_record_state().mark_torn(record.id)
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [record])
	_finish_minigame(state, [record])

	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [record])
	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.NOTHING)

	state.get_record_state().restore_torn_records()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [record])
	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.MINIGAME)


func test_can_restore_power_active_player_returns_true() -> void:
	assert_bool(WorkstationRules.can_restore_power(RoleRules.Role.CITIZEN, false)).is_true()
	assert_bool(WorkstationRules.can_restore_power(RoleRules.Role.PEDDLER, false)).is_true()


func test_can_restore_power_anyone_else_returns_false() -> void:
	assert_bool(WorkstationRules.can_restore_power(RoleRules.Role.CITIZEN, true)).is_false()
	assert_bool(WorkstationRules.can_restore_power(RoleRules.Role.PEDDLER, true)).is_false()
	assert_bool(WorkstationRules.can_restore_power(RoleRules.Role.NONE, false)).is_false()


func test_can_start_brownout_active_peddler_returns_true() -> void:
	assert_bool(WorkstationRules.can_start_brownout(RoleRules.Role.PEDDLER, false)).is_true()


func test_can_start_brownout_anyone_else_returns_false() -> void:
	assert_bool(WorkstationRules.can_start_brownout(RoleRules.Role.PEDDLER, true)).is_false()
	assert_bool(WorkstationRules.can_start_brownout(RoleRules.Role.CITIZEN, false)).is_false()
	assert_bool(WorkstationRules.can_start_brownout(RoleRules.Role.NONE, false)).is_false()


func test_can_plant_active_peddler_returns_true() -> void:
	var state := _create_state()

	assert_bool(WorkstationRules.can_plant(state, RoleRules.Role.PEDDLER, false)).is_true()


func test_can_plant_anyone_else_returns_false() -> void:
	var state := _create_state()

	assert_bool(WorkstationRules.can_plant(state, RoleRules.Role.PEDDLER, true)).is_false()
	assert_bool(WorkstationRules.can_plant(state, RoleRules.Role.CITIZEN, false)).is_false()
	assert_bool(WorkstationRules.can_plant(state, RoleRules.Role.NONE, false)).is_false()


func test_can_plant_during_brownout_returns_false() -> void:
	var state := _create_state()
	state.get_brownout_state().start(&"box_a")

	assert_bool(WorkstationRules.can_plant(state, RoleRules.Role.PEDDLER, false)).is_false()


func test_can_tear_active_player_returns_true() -> void:
	assert_bool(WorkstationRules.can_tear(RoleRules.Role.CITIZEN, false)).is_true()
	assert_bool(WorkstationRules.can_tear(RoleRules.Role.PEDDLER, false)).is_true()


func test_can_tear_voted_out_or_no_role_returns_false() -> void:
	assert_bool(WorkstationRules.can_tear(RoleRules.Role.CITIZEN, true)).is_false()
	assert_bool(WorkstationRules.can_tear(RoleRules.Role.PEDDLER, true)).is_false()
	assert_bool(WorkstationRules.can_tear(RoleRules.Role.NONE, false)).is_false()


func test_pick_record_no_records_returns_null() -> void:
	var record_state := WorkstationRecordState.new()

	assert_object(_pick_record(record_state, [])).is_null()


func test_pick_record_all_torn_returns_null() -> void:
	var record_state := WorkstationRecordState.new()
	var record := _create_record(&"record_a")
	record_state.mark_torn(record.id)

	assert_object(_pick_record(record_state, [record])).is_null()


func test_pick_record_skips_torn_and_seen_records() -> void:
	var record_state := WorkstationRecordState.new()
	var torn_record := _create_record(&"record_a")
	var seen_record := _create_record(&"record_b")
	var unseen_record := _create_record(&"record_c")
	record_state.mark_torn(torn_record.id)
	record_state.mark_seen(PLAYER_ID, POST_ID, seen_record.id)

	for i: int in range(PICK_COUNT):
		var picked := _pick_record(record_state, [torn_record, seen_record, unseen_record], i)
		assert_object(picked).is_same(unseen_record)


func test_pick_record_all_seen_reuses_one_that_is_not_torn() -> void:
	var record_state := WorkstationRecordState.new()
	var torn_record := _create_record(&"record_a")
	var seen_record := _create_record(&"record_b")
	record_state.mark_torn(torn_record.id)
	record_state.mark_seen(PLAYER_ID, POST_ID, torn_record.id)
	record_state.mark_seen(PLAYER_ID, POST_ID, seen_record.id)

	for i: int in range(PICK_COUNT):
		assert_object(_pick_record(record_state, [torn_record, seen_record], i)).is_same(
			seen_record
		)


func test_pick_record_different_seeds_can_pick_every_unseen_record() -> void:
	var record_state := WorkstationRecordState.new()
	var records: Array[WorkstationRecordResource] = [
		_create_record(&"record_a"), _create_record(&"record_b"), _create_record(&"record_c")
	]
	var picked_ids: Dictionary[StringName, bool] = {}

	for i: int in range(PICK_COUNT):
		var picked := _pick_record(record_state, records, i)
		assert_object(picked).is_not_null()
		if is_failure():
			return
		picked_ids[picked.id] = true

	assert_int(picked_ids.size()).is_equal(records.size())


func test_pick_record_does_not_mark_it_seen() -> void:
	var record_state := WorkstationRecordState.new()
	var record := _create_record(&"record_a")

	_pick_record(record_state, [record])

	assert_bool(record_state.has_seen(PLAYER_ID, POST_ID, record.id)).is_false()


func test_pick_record_active_fake_returns_it_even_when_seen() -> void:
	var record_state := WorkstationRecordState.new()
	var fake := _create_record(&"record_b")
	record_state.plant_fake(WORKSTATION_ID, POST_ID, fake)
	record_state.mark_seen(PLAYER_ID, POST_ID, fake.id)

	for i: int in range(PICK_COUNT):
		var picked := _pick_record(record_state, [_create_record(&"record_a")], i)
		assert_object(picked).is_same(fake)


func test_pick_record_active_fake_without_genuine_records_returns_it() -> void:
	var record_state := WorkstationRecordState.new()
	var fake := _create_record(&"record_a")
	record_state.plant_fake(WORKSTATION_ID, POST_ID, fake)

	assert_object(_pick_record(record_state, [])).is_same(fake)


func test_pick_record_fake_at_another_workstation_returns_genuine() -> void:
	var record_state := WorkstationRecordState.new()
	var genuine_record := _create_record(&"record_a")
	record_state.plant_fake(&"pisonet", POST_ID, _create_record(&"record_b"))

	assert_object(_pick_record(record_state, [genuine_record])).is_same(genuine_record)


func test_finish_minigame_reveals_record_and_marks_it_seen() -> void:
	var state := _create_state()
	var record := _create_record(&"record_a")
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	var finished: bool = _finish_minigame(state, [record])

	assert_bool(finished).is_true()
	assert_object(state.get_investigation(PLAYER_ID).record).is_same(record)
	assert_bool(state.get_record_state().has_seen(PLAYER_ID, POST_ID, record.id)).is_true()


func test_finish_minigame_no_records_ends_with_nothing() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	var finished: bool = _finish_minigame(state, [])

	assert_bool(finished).is_true()
	assert_int(state.get_investigation(PLAYER_ID).current_phase).is_equal(
		WorkstationInvestigation.Phase.NOTHING
	)


func test_finish_minigame_without_investigation_returns_false() -> void:
	var state := _create_state()
	var record := _create_record(&"record_a")

	var finished: bool = _finish_minigame(state, [record])

	assert_bool(finished).is_false()
	assert_bool(state.get_record_state().has_seen(PLAYER_ID, POST_ID, record.id)).is_false()


func test_finish_minigame_twice_keeps_first_record_and_marks_nothing_else() -> void:
	var state := _create_state()
	var first_record := _create_record(&"record_a")
	var second_record := _create_record(&"record_b")
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [first_record])

	var finished: bool = _finish_minigame(state, [first_record, second_record])

	assert_bool(finished).is_false()
	assert_object(state.get_investigation(PLAYER_ID).record).is_same(first_record)
	assert_bool(state.get_record_state().has_seen(PLAYER_ID, POST_ID, second_record.id)).is_false()


func test_finish_minigame_later_check_gives_the_unseen_record() -> void:
	var state := _create_state()
	var first_record := _create_record(&"record_a")
	var second_record := _create_record(&"record_b")
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [first_record])
	WorkstationRules.start_activity_check(state, PLAYER_ID, &"pisonet_east", POST_ID, [])
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	_finish_minigame(state, [first_record, second_record])

	assert_object(state.get_investigation(PLAYER_ID).record).is_same(second_record)


func test_finish_minigame_after_only_record_is_torn_ends_with_nothing() -> void:
	var state := _create_state()
	var record := _create_record(&"record_a")
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [record])
	state.tear_record(PLAYER_ID)
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	_finish_minigame(state, [record])

	assert_int(state.get_investigation(PLAYER_ID).current_phase).is_equal(
		WorkstationInvestigation.Phase.NOTHING
	)


func test_finish_minigame_west_pisonet_reveals_fake_planted_under_shared_id() -> void:
	var state := _create_state()
	var fake := _create_record(&"record_b")
	state.get_record_state().plant_fake(&"pisonet", POST_ID, fake)
	WorkstationRules.start_activity_check(state, PLAYER_ID, &"pisonet_west", POST_ID, [])

	_finish_minigame(state, [_create_record(&"record_a")])

	assert_object(state.get_investigation(PLAYER_ID).record).is_same(fake)


func test_tear_record_peddler_tears_fake_blocks_planting_for_that_post() -> void:
	var state := _create_state()
	_reveal_fake(state)

	var refusal := WorkstationRules.tear_record(state, PLAYER_ID, RoleRules.Role.PEDDLER, false)

	assert_object(refusal).is_null()
	assert_bool(_can_plant_again(state)).is_false()


func test_tear_record_citizen_tears_fake_allows_planting_again() -> void:
	var state := _create_state()
	_reveal_fake(state)

	var refusal := WorkstationRules.tear_record(state, PLAYER_ID, RoleRules.Role.CITIZEN, false)

	assert_object(refusal).is_null()
	assert_bool(_can_plant_again(state)).is_true()


func test_tear_record_peddler_tears_genuine_allows_planting() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [_create_record(&"record_a")])

	var refusal := WorkstationRules.tear_record(state, PLAYER_ID, RoleRules.Role.PEDDLER, false)

	assert_object(refusal).is_null()
	assert_bool(_can_plant_again(state)).is_true()


func test_tear_record_voted_out_refuses_and_keeps_record() -> void:
	var state := _create_state()
	_reveal_fake(state)

	var refusal := WorkstationRules.tear_record(state, PLAYER_ID, RoleRules.Role.CITIZEN, true)

	assert_int(refusal.reason).is_equal(TearRefusal.Reason.NOT_ALLOWED)
	assert_bool(state.get_investigation(PLAYER_ID).can_give_verdict()).is_true()


func test_tear_record_without_revealed_record_refuses() -> void:
	var state := _create_state()
	var peddler := RoleRules.Role.PEDDLER

	var before_check := WorkstationRules.tear_record(state, PLAYER_ID, peddler, false)
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	var during_minigame := WorkstationRules.tear_record(state, PLAYER_ID, peddler, false)

	assert_int(before_check.reason).is_equal(TearRefusal.Reason.NO_RECORD)
	assert_int(during_minigame.reason).is_equal(TearRefusal.Reason.NO_RECORD)
	assert_bool(_can_plant_again(state)).is_true()


func test_tear_record_during_brownout_refuses_and_keeps_record() -> void:
	var state := _create_state()
	_reveal_fake(state)
	state.get_brownout_state().start(&"box_a")

	var refusal := WorkstationRules.tear_record(state, PLAYER_ID, RoleRules.Role.CITIZEN, false)

	assert_int(refusal.reason).is_equal(TearRefusal.Reason.WORKSTATION_UNPOWERED)
	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)


func test_cancel_unpowered_minigames_returns_players_at_workstations_that_need_power() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	WorkstationRules.start_activity_check(state, &"player_ben", &"pisonet_west", POST_ID, [])
	WorkstationRules.start_activity_check(state, &"player_cy", &"barangay_hall", POST_ID, [])
	state.get_brownout_state().start(&"box_a")

	var cancelled_player_ids := WorkstationRules.cancel_unpowered_minigames(state)

	assert_array(cancelled_player_ids).contains_exactly([PLAYER_ID])
	assert_object(state.get_investigation(PLAYER_ID)).is_null()
	assert_object(state.get_investigation(&"player_ben")).is_not_null()
	assert_object(state.get_investigation(&"player_cy")).is_not_null()


func test_cancel_unpowered_minigames_keeps_revealed_record() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [_create_record(&"record_a")])
	state.get_brownout_state().start(&"box_a")

	assert_array(WorkstationRules.cancel_unpowered_minigames(state)).is_empty()
	assert_int(_get_phase(state)).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)


func test_cancel_unpowered_minigames_without_brownout_cancels_nothing() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	assert_array(WorkstationRules.cancel_unpowered_minigames(state)).is_empty()
	assert_object(state.get_investigation(PLAYER_ID)).is_not_null()


func test_start_activity_check_closed_post_refuses_and_saves_nothing() -> void:
	var state := _create_state()
	state.get_verdict_state().close_post(PLAYER_ID, POST_ID)

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, WORKSTATION_ID, POST_ID, []
	)

	assert_object(refusal).is_not_null()
	if is_failure():
		return
	assert_int(refusal.reason).is_equal(CheckRefusal.Reason.POST_CLOSED)
	assert_object(state.get_investigation(PLAYER_ID)).is_null()


func test_start_activity_check_post_closed_by_another_player_is_allowed() -> void:
	var state := _create_state()
	state.get_verdict_state().close_post(&"player_ben", POST_ID)

	var refusal := WorkstationRules.start_activity_check(
		state, PLAYER_ID, WORKSTATION_ID, POST_ID, []
	)

	assert_object(refusal).is_null()


func test_validate_verdict_revealed_record_is_allowed() -> void:
	var state := _create_state()
	_reveal_record_at(state, WORKSTATION_ID)

	assert_object(WorkstationRules.validate_verdict(state, PLAYER_ID)).is_null()


func test_validate_verdict_without_investigation_refuses() -> void:
	var state := _create_state()

	var refusal := WorkstationRules.validate_verdict(state, PLAYER_ID)
	assert_int(refusal.reason).is_equal(VerdictRefusal.Reason.NO_RECORD)


func test_validate_verdict_unregistered_workstation_refuses() -> void:
	var state := _create_state()
	state.start_investigation(PLAYER_ID, &"unregistered", state.get_post(POST_ID))
	state.complete_minigame(PLAYER_ID, _create_record(&"record_a"))

	var refusal := WorkstationRules.validate_verdict(state, PLAYER_ID)
	assert_object(refusal).is_not_null()
	assert_int(refusal.reason).is_equal(VerdictRefusal.Reason.NO_RECORD)


func test_validate_verdict_unfinished_minigame_refuses() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])

	var refusal := WorkstationRules.validate_verdict(state, PLAYER_ID)
	assert_int(refusal.reason).is_equal(VerdictRefusal.Reason.NO_RECORD)


func test_validate_verdict_nothing_here_refuses() -> void:
	var state := _create_state()
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [])

	var refusal := WorkstationRules.validate_verdict(state, PLAYER_ID)
	assert_int(refusal.reason).is_equal(VerdictRefusal.Reason.NO_RECORD)


func test_validate_verdict_torn_record_refuses() -> void:
	var state := _create_state()
	_reveal_record_at(state, WORKSTATION_ID)
	state.tear_record(PLAYER_ID)

	var refusal := WorkstationRules.validate_verdict(state, PLAYER_ID)
	assert_int(refusal.reason).is_equal(VerdictRefusal.Reason.NO_RECORD)


func test_validate_verdict_closed_post_refuses() -> void:
	var state := _create_state()
	_reveal_record_at(state, WORKSTATION_ID)
	state.get_verdict_state().close_post(PLAYER_ID, POST_ID)

	var refusal := WorkstationRules.validate_verdict(state, PLAYER_ID)
	assert_int(refusal.reason).is_equal(VerdictRefusal.Reason.POST_CLOSED)


func test_validate_verdict_brownout_refuses_until_power_is_restored() -> void:
	var state := _create_state()
	_reveal_record_at(state, WORKSTATION_ID)
	state.get_brownout_state().start(&"box_a")

	var during_brownout := WorkstationRules.validate_verdict(state, PLAYER_ID)
	state.get_brownout_state().restore(&"box_a")

	assert_int(during_brownout.reason).is_equal(VerdictRefusal.Reason.WORKSTATION_UNPOWERED)
	assert_object(WorkstationRules.validate_verdict(state, PLAYER_ID)).is_null()


func test_validate_verdict_brownout_at_battery_powered_workstation_is_allowed() -> void:
	var state := _create_state()
	_reveal_record_at(state, &"pisonet_west")
	state.get_brownout_state().start(&"box_a")

	assert_object(WorkstationRules.validate_verdict(state, PLAYER_ID)).is_null()


func test_accept_verdict_closes_post_and_ends_investigation() -> void:
	var state := _create_state()
	_reveal_record_at(state, WORKSTATION_ID)

	var refusal := WorkstationRules.accept_verdict(state, PLAYER_ID)

	assert_object(refusal).is_null()
	assert_bool(state.get_verdict_state().is_post_closed(PLAYER_ID, POST_ID)).is_true()
	assert_object(state.get_investigation(PLAYER_ID)).is_null()


func test_accept_verdict_twice_refuses() -> void:
	var state := _create_state()
	_reveal_record_at(state, WORKSTATION_ID)
	WorkstationRules.accept_verdict(state, PLAYER_ID)

	var refusal := WorkstationRules.accept_verdict(state, PLAYER_ID)
	assert_int(refusal.reason).is_equal(VerdictRefusal.Reason.NO_RECORD)


func test_accept_verdict_during_brownout_refuses_and_changes_nothing() -> void:
	var state := _create_state()
	_reveal_record_at(state, WORKSTATION_ID)
	var investigation := state.get_investigation(PLAYER_ID)
	state.get_brownout_state().start(&"box_a")

	var refusal := WorkstationRules.accept_verdict(state, PLAYER_ID)

	assert_int(refusal.reason).is_equal(VerdictRefusal.Reason.WORKSTATION_UNPOWERED)
	assert_bool(state.get_verdict_state().is_post_closed(PLAYER_ID, POST_ID)).is_false()
	assert_object(state.get_investigation(PLAYER_ID)).is_same(investigation)


func _get_phase(state: WorkstationState) -> WorkstationInvestigation.Phase:
	return state.get_investigation(PLAYER_ID).current_phase


func _reveal_record_at(state: WorkstationState, physical_id: StringName) -> void:
	WorkstationRules.start_activity_check(state, PLAYER_ID, physical_id, POST_ID, [])
	_finish_minigame(state, [_create_record(&"record_a")])


func _reveal_fake(state: WorkstationState) -> void:
	state.get_record_state().plant_fake(WORKSTATION_ID, POST_ID, _create_record(&"fake_a"))
	WorkstationRules.start_activity_check(state, PLAYER_ID, WORKSTATION_ID, POST_ID, [])
	_finish_minigame(state, [])


func _can_plant_again(state: WorkstationState) -> bool:
	return state.get_record_state().plant_fake(WORKSTATION_ID, POST_ID, _create_record(&"fake_b"))


func _finish_minigame(state: WorkstationState, records: Array[WorkstationRecordResource]) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0
	return WorkstationRules.finish_minigame(state, PLAYER_ID, records, rng)


func _pick_record(
	record_state: WorkstationRecordState,
	records: Array[WorkstationRecordResource],
	random_seed: int = 0
) -> WorkstationRecordResource:
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	return WorkstationRules.pick_record(
		record_state, WORKSTATION_ID, PLAYER_ID, POST_ID, records, rng
	)


func _create_record(id: StringName) -> WorkstationRecordResource:
	var record := TestRecord.new()
	record.id = id
	return record


func _create_state() -> WorkstationState:
	var post := PostResource.new()
	post.id = POST_ID
	var posts: Array[PostResource] = [post]
	var state := WorkstationState.new(posts)
	var print_shop := _create_workstation(
		WORKSTATION_ID, WorkstationResource.PowerBehavior.REQUIRES_POWER
	)
	var pisonet := _create_workstation(
		&"pisonet", WorkstationResource.PowerBehavior.BATTERY_POWERED
	)
	var barangay_hall := _create_workstation(
		&"barangay_hall", WorkstationResource.PowerBehavior.UNAFFECTED
	)
	state.register_workstation(WORKSTATION_ID, print_shop)
	state.register_workstation(&"pisonet_east", pisonet)
	state.register_workstation(&"pisonet_west", pisonet)
	state.register_workstation(&"barangay_hall", barangay_hall)
	return state


func _create_workstation(
	workstation_id: StringName, power_behavior: WorkstationResource.PowerBehavior
) -> WorkstationResource:
	var workstation := WorkstationResource.new()
	workstation.workstation_id = workstation_id
	workstation.power_behavior = power_behavior
	return workstation


class TestRecord:
	extends WorkstationRecordResource
