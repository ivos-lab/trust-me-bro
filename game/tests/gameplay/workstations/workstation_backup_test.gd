extends GdUnitTestSuite

## Tests what a new host still knows after it restores the old host's backup.

const CITIZEN_ID := &"player_citizen"
const OTHER_ID := &"player_other"
const POST_ID := &"post_1"
const OTHER_POST_ID := &"post_2"
const PISONET := &"pisonet"
const BOX_ID := &"box_a"

var _posts: Array[PostResource] = []
var _record: WorkstationRecordResource
var _fake: WorkstationRecordResource
var _state: WorkstationState


func before_test() -> void:
	_posts = [_create_post(POST_ID), _create_post(OTHER_POST_ID)]
	_record = _create_record(&"pisonet_001")
	_fake = _create_record(&"pisonet_002")
	_state = _create_state(_posts)


func test_finished_result_is_kept() -> void:
	_finish_check(CITIZEN_ID, _record)

	var restored := _hand_over()

	var investigation := restored.get_investigation(CITIZEN_ID)
	assert_object(investigation).is_not_null()
	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)
	assert_object(investigation.record).is_same(_record)
	assert_object(WorkstationRules.validate_verdict(restored, CITIZEN_ID)).is_null()


func test_nothing_result_is_kept() -> void:
	_finish_check(CITIZEN_ID, null)

	var investigation := _hand_over().get_investigation(CITIZEN_ID)

	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.NOTHING)


func test_result_without_a_record_looks_none_up() -> void:
	_finish_check(CITIZEN_ID, null)
	var looked_up_ids: Array[StringName] = []

	_create_state(_posts).restore_backup(
		_state.to_backup(),
		func(record_id: StringName) -> WorkstationRecordResource:
			looked_up_ids.append(record_id)
			return null
	)

	assert_array(looked_up_ids).is_empty()


func test_unfinished_minigame_is_dropped() -> void:
	_state.start_investigation(CITIZEN_ID, PISONET, _posts[0])

	assert_object(_hand_over().get_investigation(CITIZEN_ID)).is_null()


func test_closed_post_stays_closed_only_for_that_player() -> void:
	_finish_check(CITIZEN_ID, _record)
	WorkstationRules.accept_verdict(_state, CITIZEN_ID)

	var restored := _hand_over()

	assert_bool(restored.get_verdict_state().is_post_closed(CITIZEN_ID, POST_ID)).is_true()
	assert_bool(restored.get_verdict_state().is_post_closed(OTHER_ID, POST_ID)).is_false()


func test_seen_and_torn_records_are_kept() -> void:
	_state.get_record_state().mark_seen(CITIZEN_ID, POST_ID, _record.id)
	_state.get_record_state().mark_workstation_checked(CITIZEN_ID, POST_ID, PISONET)
	_state.get_record_state().mark_torn(_record.id)

	var restored := _hand_over().get_record_state()

	assert_bool(restored.has_seen(CITIZEN_ID, POST_ID, _record.id)).is_true()
	assert_int(restored.count_checked_workstations(CITIZEN_ID, POST_ID)).is_equal(1)
	assert_bool(restored.is_torn(_record.id)).is_true()


func test_planted_fake_can_still_be_torn_as_a_fake() -> void:
	_state.get_record_state().plant_fake(PISONET, POST_ID, _fake)
	_finish_check(CITIZEN_ID, _fake)

	var restored := _hand_over()

	assert_bool(restored.is_viewing_fake(CITIZEN_ID)).is_true()
	assert_bool(restored.tear_record(CITIZEN_ID)).is_true()
	assert_object(restored.get_record_state().get_active_fake(PISONET, POST_ID)).is_null()


func test_blocked_planting_stays_blocked() -> void:
	_state.get_record_state().block_planting(POST_ID)

	var restored := _hand_over().get_record_state()

	assert_bool(restored.plant_fake(PISONET, POST_ID, _fake)).is_false()
	assert_bool(restored.plant_fake(PISONET, OTHER_POST_ID, _fake)).is_true()


func test_brownout_and_cooldown_are_kept() -> void:
	_state.get_brownout_state().start(BOX_ID)

	var restored := _hand_over().get_brownout_state()

	assert_bool(restored.is_active()).is_true()
	assert_bool(restored.restore(BOX_ID)).is_true()
	assert_bool(restored.start(BOX_ID)).is_false()
	restored.advance_cooldown(BrownoutState.COOLDOWN_SECONDS)
	assert_bool(restored.start(BOX_ID)).is_true()


func test_post_the_new_host_never_got_drops_only_that_check() -> void:
	_finish_check(CITIZEN_ID, _record)
	_state.start_investigation(OTHER_ID, PISONET, _posts[1])
	_state.complete_minigame(OTHER_ID, null)

	var restored := _hand_over([_posts[1]])

	assert_object(restored.get_investigation(CITIZEN_ID)).is_null()
	assert_object(restored.get_investigation(OTHER_ID)).is_not_null()


func test_missing_backup_starts_empty() -> void:
	var restored := _create_state(_posts)

	restored.restore_backup({}, _find_record)

	assert_array(restored.get_investigating_player_ids()).is_empty()
	assert_bool(restored.get_brownout_state().is_active()).is_false()


## The backup is sent to another phone, so it may hold only values that can travel.
func test_backup_holds_no_objects() -> void:
	_state.get_record_state().plant_fake(PISONET, POST_ID, _fake)
	_finish_check(CITIZEN_ID, _fake)
	var backup := _state.to_backup()

	assert_that(bytes_to_var(var_to_bytes(backup))).is_equal(backup)
	assert_str(var_to_str(backup)).not_contains("Object(")


## Sends the backup through bytes, as the network does, and restores it as a new host would.
func _hand_over(landed_posts: Array[PostResource] = _posts) -> WorkstationState:
	var received: Dictionary = bytes_to_var(var_to_bytes(_state.to_backup()))
	var restored := _create_state(landed_posts)
	restored.restore_backup(received, _find_record)
	return restored


func _finish_check(player_id: StringName, record: WorkstationRecordResource) -> void:
	_state.start_investigation(player_id, PISONET, _posts[0])
	_state.complete_minigame(player_id, record)


func _find_record(record_id: StringName) -> WorkstationRecordResource:
	for record: WorkstationRecordResource in [_record, _fake]:
		if record.id == record_id:
			return record
	return null


func _create_state(posts: Array[PostResource]) -> WorkstationState:
	var state := WorkstationState.new(posts)
	var pisonet := WorkstationResource.new()
	pisonet.workstation_id = PISONET
	state.register_workstation(&"pisonet_east", pisonet)
	return state


func _create_post(post_id: StringName) -> PostResource:
	var post := PostResource.new()
	post.id = post_id
	return post


func _create_record(record_id: StringName) -> WorkstationRecordResource:
	var record := TestRecord.new()
	record.id = record_id
	record.workstation_id = PISONET
	return record


class TestRecord:
	extends WorkstationRecordResource
