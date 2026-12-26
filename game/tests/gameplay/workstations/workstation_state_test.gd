# gdlint: disable=max-public-methods
extends GdUnitTestSuite

## Tests for registering workstations, tearing records and cancelling unfinished minigames.

const WORKSTATION_ID := &"print_shop"
const POST_ID := &"post_1"
const ANA := &"player_ana"
const BEN := &"player_ben"


func test_tear_record_same_record_tears_it_for_every_viewer() -> void:
	var state := WorkstationState.new()
	var record := TestRecord.new()
	_reveal_record(state, ANA, record)
	_reveal_record(state, BEN, record)

	var changed: bool = state.tear_record(ANA)

	assert_bool(changed).is_true()
	assert_int(_get_phase(state, ANA)).is_equal(WorkstationInvestigation.Phase.RECORD_TORN)
	assert_int(_get_phase(state, BEN)).is_equal(WorkstationInvestigation.Phase.RECORD_TORN)


func test_tear_record_different_record_at_same_workstation_keeps_it() -> void:
	var state := WorkstationState.new()
	var other_record := TestRecord.new()
	_reveal_record(state, ANA, TestRecord.new())
	_reveal_record(state, BEN, other_record)

	state.tear_record(ANA)

	assert_int(_get_phase(state, BEN)).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)
	assert_object(state.get_investigation(BEN).record).is_same(other_record)


func test_tear_record_remembers_it_as_torn() -> void:
	var state := WorkstationState.new()
	var record := TestRecord.new()
	record.id = &"record_a"
	_reveal_record(state, ANA, record)

	state.tear_record(ANA)

	assert_bool(state.get_record_state().is_torn(record.id)).is_true()


func test_is_viewing_fake_viewing_the_planted_fake_returns_true() -> void:
	var state := WorkstationState.new()
	var fake := _create_record(&"fake_a")
	state.get_record_state().plant_fake(WORKSTATION_ID, POST_ID, fake)
	_reveal_record(state, ANA, fake)

	assert_bool(state.is_viewing_fake(ANA)).is_true()


func test_is_viewing_fake_genuine_revealed_before_planting_returns_false() -> void:
	var state := WorkstationState.new()
	_reveal_record(state, ANA, _create_record(&"record_a"))
	state.get_record_state().plant_fake(WORKSTATION_ID, POST_ID, _create_record(&"fake_a"))

	assert_bool(state.is_viewing_fake(ANA)).is_false()


func test_is_viewing_fake_without_fake_or_record_returns_false() -> void:
	var state := WorkstationState.new()

	assert_bool(state.is_viewing_fake(ANA)).is_false()

	_reveal_record(state, ANA, null)
	_reveal_record(state, BEN, _create_record(&"record_a"))

	assert_bool(state.is_viewing_fake(ANA)).is_false()
	assert_bool(state.is_viewing_fake(BEN)).is_false()


func test_tear_record_fake_removes_it_without_marking_it_torn() -> void:
	var state := WorkstationState.new()
	var fake := _create_record(&"fake_a")
	state.get_record_state().plant_fake(WORKSTATION_ID, POST_ID, fake)
	_reveal_record(state, ANA, fake)

	var changed: bool = state.tear_record(ANA)

	assert_bool(changed).is_true()
	assert_object(state.get_record_state().get_active_fake(WORKSTATION_ID, POST_ID)).is_null()
	assert_bool(state.get_record_state().is_torn(fake.id)).is_false()


func test_tear_record_genuine_keeps_fake_planted_afterwards() -> void:
	var state := WorkstationState.new()
	var record := _create_record(&"record_a")
	var fake := _create_record(&"fake_a")
	_reveal_record(state, ANA, record)
	state.get_record_state().plant_fake(WORKSTATION_ID, POST_ID, fake)

	state.tear_record(ANA)

	assert_bool(state.get_record_state().is_torn(record.id)).is_true()
	assert_object(state.get_record_state().get_active_fake(WORKSTATION_ID, POST_ID)).is_same(fake)


func test_tear_record_fake_only_affects_viewers_of_same_workstation_and_post() -> void:
	var state := WorkstationState.new()
	var fake := _create_record(&"fake_a")
	for place: Array in [
		[WORKSTATION_ID, POST_ID], [&"pisonet", POST_ID], [WORKSTATION_ID, &"post_2"]
	]:
		state.get_record_state().plant_fake(place[0], place[1], fake)
	_reveal_record(state, ANA, fake)
	_reveal_record(state, BEN, fake)
	_reveal_record(state, &"player_cy", fake, &"pisonet")
	_reveal_record(state, &"player_dee", fake, WORKSTATION_ID, &"post_2")

	state.tear_record(ANA)

	assert_int(_get_phase(state, BEN)).is_equal(WorkstationInvestigation.Phase.RECORD_TORN)
	assert_int(_get_phase(state, &"player_cy")).is_equal(
		WorkstationInvestigation.Phase.RECORD_REVEALED
	)
	assert_int(_get_phase(state, &"player_dee")).is_equal(
		WorkstationInvestigation.Phase.RECORD_REVEALED
	)


func test_tear_record_genuine_affects_viewers_at_every_post() -> void:
	var state := WorkstationState.new()
	var record := _create_record(&"record_a")
	_reveal_record(state, ANA, record)
	_reveal_record(state, BEN, record, WORKSTATION_ID, &"post_2")

	state.tear_record(ANA)

	assert_int(_get_phase(state, BEN)).is_equal(WorkstationInvestigation.Phase.RECORD_TORN)


func test_tear_record_player_without_investigation_returns_false() -> void:
	var state := WorkstationState.new()

	var changed: bool = state.tear_record(ANA)

	assert_bool(changed).is_false()


func test_cancel_minigame_unfinished_erases_investigation() -> void:
	var state := WorkstationState.new()
	state.start_investigation(ANA, WORKSTATION_ID, PostResource.new())

	var cancelled: bool = state.cancel_minigame(ANA)

	assert_bool(cancelled).is_true()
	assert_object(state.get_investigation(ANA)).is_null()


func test_cancel_minigame_finished_check_keeps_result() -> void:
	var state := WorkstationState.new()
	_reveal_record(state, ANA, _create_record(&"record_a"))
	_reveal_record(state, BEN, null)

	assert_bool(state.cancel_minigame(ANA)).is_false()
	assert_bool(state.cancel_minigame(BEN)).is_false()
	assert_object(state.get_investigation(ANA)).is_not_null()
	assert_object(state.get_investigation(BEN)).is_not_null()


func test_cancel_minigame_without_investigation_returns_false() -> void:
	assert_bool(WorkstationState.new().cancel_minigame(ANA)).is_false()


func test_cancel_all_minigames_returns_only_the_cancelled_players() -> void:
	var state := WorkstationState.new()
	_reveal_record(state, ANA, _create_record(&"record_a"))
	state.start_investigation(BEN, WORKSTATION_ID, PostResource.new())
	state.start_investigation(&"player_cy", &"pisonet", PostResource.new())

	var cancelled_player_ids: Array[StringName] = state.cancel_all_minigames()

	assert_array(cancelled_player_ids).contains_exactly_in_any_order([BEN, &"player_cy"])
	assert_array(state.get_investigating_player_ids()).contains_exactly([ANA])


func test_get_workstation_by_shared_id_finds_only_shared_ids() -> void:
	var state := WorkstationState.new()
	var pisonet := _create_workstation(&"pisonet")
	state.register_workstation(&"pisonet_east", pisonet)

	assert_object(state.get_workstation_by_shared_id(&"pisonet")).is_same(pisonet)
	assert_object(state.get_workstation_by_shared_id(&"pisonet_east")).is_null()


func test_register_workstation_two_physical_ids_share_one_workstation() -> void:
	var state := WorkstationState.new()
	var pisonet := _create_workstation(&"pisonet")

	var east_added: bool = state.register_workstation(&"pisonet_east", pisonet)
	var west_added: bool = state.register_workstation(&"pisonet_west", pisonet)

	assert_bool(east_added).is_true()
	assert_bool(west_added).is_true()
	assert_object(state.get_workstation_resource(&"pisonet_east")).is_same(pisonet)
	assert_object(state.get_workstation_resource(&"pisonet_west")).is_same(pisonet)


func test_register_workstation_duplicate_physical_id_keeps_first() -> void:
	var state := WorkstationState.new()
	var first := _create_workstation(&"pisonet")
	state.register_workstation(&"pisonet_east", first)

	var added: bool = state.register_workstation(
		&"pisonet_east", _create_workstation(WORKSTATION_ID)
	)

	assert_bool(added).is_false()
	assert_object(state.get_workstation_resource(&"pisonet_east")).is_same(first)


func test_register_workstation_empty_physical_id_returns_false() -> void:
	var state := WorkstationState.new()

	var added: bool = state.register_workstation(&"", _create_workstation(WORKSTATION_ID))

	assert_bool(added).is_false()
	assert_object(state.get_workstation_resource(&"")).is_null()


func test_register_workstation_missing_resource_returns_false() -> void:
	var state := WorkstationState.new()

	var added: bool = state.register_workstation(WORKSTATION_ID, null)

	assert_bool(added).is_false()


func test_register_workstation_empty_workstation_id_returns_false() -> void:
	var state := WorkstationState.new()

	var added: bool = state.register_workstation(WORKSTATION_ID, _create_workstation(&""))

	assert_bool(added).is_false()
	assert_object(state.get_workstation_resource(WORKSTATION_ID)).is_null()


func _create_workstation(workstation_id: StringName) -> WorkstationResource:
	var workstation := WorkstationResource.new()
	workstation.workstation_id = workstation_id
	return workstation


func _create_record(id: StringName) -> WorkstationRecordResource:
	var record := TestRecord.new()
	record.id = id
	return record


func _reveal_record(
	state: WorkstationState,
	player_id: StringName,
	record: WorkstationRecordResource,
	workstation_id: StringName = WORKSTATION_ID,
	post_id: StringName = POST_ID
) -> void:
	var post := PostResource.new()
	post.id = post_id
	state.start_investigation(player_id, workstation_id, post)
	state.complete_minigame(player_id, record)


func _get_phase(state: WorkstationState, player_id: StringName) -> WorkstationInvestigation.Phase:
	return state.get_investigation(player_id).current_phase


class TestRecord:
	extends WorkstationRecordResource
