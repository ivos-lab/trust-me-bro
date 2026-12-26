extends GdUnitTestSuite

## Tests the whole Lost and Found flow on one device, from picking a post to the reply it shows.

const SCENE := "res://debug/test_scenes/lost_and_found/lost_and_found_debug.tscn"
const POST_WITH_RECORDS := &"post_017"
const POST_WITH_ONE_RECORD := &"post_063"
const POST_WITHOUT_RECORDS := &"post_088"

var _debug: LostAndFoundDebug
var _east: LostAndFound
var _west: LostAndFound


func before_test() -> void:
	_debug = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(_debug)
	_east = _debug.get_node("%LostAndFoundEast")
	_west = _debug.get_node("%LostAndFoundWest")


func test_mock_situation_is_valid() -> void:
	assert_str(SituationLoader.validate_situation(_debug.situation)).is_empty()


func test_mock_records_are_complete_and_about_real_posts() -> void:
	var post_ids: Array = _debug.situation.posts.map(
		func(post: PostResource) -> StringName: return post.id
	)

	for record: LostAndFoundRecordResource in _get_all_records():
		assert_str(record.find_problem()).is_empty()
		assert_array(record.related_post_ids).is_not_empty()
		assert_array(post_ids).contains(record.related_post_ids)


func test_mock_records_have_unique_ids() -> void:
	var record_ids: Dictionary[StringName, bool] = {}
	for record: LostAndFoundRecordResource in _get_all_records():
		record_ids[record.id] = true

	assert_int(record_ids.size()).is_equal(_get_all_records().size())


func test_to_public_dict_leaves_out_host_only_fields() -> void:
	var public_fields := _debug.planted_fake_records[0].to_public_dict()

	assert_array(public_fields.keys()).contains_exactly_in_any_order(
		["id", "workstation_id", "title", "body", "item_name", "found_at", "logged_at"]
	)


func test_finish_minigame_with_records_shows_a_record() -> void:
	_check(_east, POST_WITH_RECORDS)

	assert_that(_east.get_shown_state()).is_equal(LostAndFound.STATE_RECORD)


func test_finish_minigame_without_records_shows_nothing_here() -> void:
	_check(_east, POST_WITHOUT_RECORDS)

	assert_that(_east.get_shown_state()).is_equal(LostAndFound.STATE_NOTHING)


func test_request_check_at_the_other_desk_shows_the_saved_record() -> void:
	_check(_east, POST_WITH_RECORDS)
	_east.cancel_check()

	_west.request_check(POST_WITH_RECORDS)

	assert_that(_west.get_shown_state()).is_equal(LostAndFound.STATE_RECORD)
	assert_bool(_east.is_open()).is_false()


func test_give_verdict_shows_the_answer_and_closes_the_post() -> void:
	_check(_east, POST_WITH_RECORDS)

	_east.give_verdict(VerdictState.Verdict.REPORT)

	assert_that(_east.get_shown_state()).is_equal(LostAndFound.STATE_ANSWERED)
	assert_str(_get_message(_east)).is_equal(LostAndFound.CORRECT_MESSAGE)
	_east.cancel_check()
	_east.request_check(POST_WITH_RECORDS)
	assert_bool(_east.is_open()).is_false()


func test_give_verdict_wrong_does_not_say_the_right_answer() -> void:
	_check(_east, POST_WITH_RECORDS)

	_east.give_verdict(VerdictState.Verdict.SHARE)

	assert_str(_get_message(_east)).is_equal(LostAndFound.WRONG_MESSAGE)


func test_give_verdict_undecided_without_enough_evidence_is_correct() -> void:
	_check(_east, POST_WITH_ONE_RECORD)

	_east.give_verdict(VerdictState.Verdict.UNDECIDED)

	assert_str(_get_message(_east)).is_equal(LostAndFound.CORRECT_UNDECIDED_MESSAGE)


func test_give_verdict_voted_out_shows_the_result_and_that_it_does_not_count() -> void:
	_press("VotedOutButton")
	_check(_east, POST_WITH_RECORDS)

	_east.give_verdict(VerdictState.Verdict.REPORT)

	assert_str(_get_message(_east)).contains(LostAndFound.CORRECT_MESSAGE)
	assert_str(_get_message(_east)).contains(LostAndFound.VOTED_OUT_MESSAGE)


func test_request_tear_planted_fake_says_it_was_fake() -> void:
	_press("PlantButton")
	_check(_east, POST_WITH_ONE_RECORD)

	_east.request_tear()

	assert_that(_east.get_shown_state()).is_equal(LostAndFound.STATE_TORN)
	assert_str(_get_message(_east)).contains("It was fake")


func test_other_player_tear_removes_the_record_until_the_meeting_ends() -> void:
	_check(_east, POST_WITH_ONE_RECORD)

	_press("OtherTearButton")

	assert_that(_east.get_shown_state()).is_equal(LostAndFound.STATE_TORN)
	_check(_east, POST_WITH_ONE_RECORD)
	assert_that(_east.get_shown_state()).is_equal(LostAndFound.STATE_NOTHING)
	_press("MeetingButton")
	_press("MeetingButton")
	_check(_east, POST_WITH_ONE_RECORD)
	assert_that(_east.get_shown_state()).is_equal(LostAndFound.STATE_RECORD)


func test_cut_power_during_the_minigame_closes_it() -> void:
	_east.request_check(POST_WITH_RECORDS)

	_press("PowerButton")

	assert_bool(_east.is_open()).is_false()


func test_cut_power_with_a_record_leaves_only_close_working() -> void:
	_check(_east, POST_WITH_RECORDS)

	_press("PowerButton")

	assert_bool((_east.get_node("%ShareButton") as TextureButton).disabled).is_true()
	assert_bool((_east.get_node("%CloseButton") as TextureButton).disabled).is_false()
	_press("PowerButton")
	assert_bool((_east.get_node("%ShareButton") as TextureButton).disabled).is_false()


func test_reset_forgets_closed_posts() -> void:
	_check(_east, POST_WITH_RECORDS)
	_east.give_verdict(VerdictState.Verdict.SHARE)

	_press("ResetButton")
	_east.request_check(POST_WITH_RECORDS)

	assert_that(_east.get_shown_state()).is_equal(LostAndFound.STATE_MINIGAME)


func _check(station: LostAndFound, post_id: StringName) -> void:
	station.request_check(post_id)
	station.finish_activity()


func _press(button_name: String) -> void:
	(_debug.get_node("%" + button_name) as Button).pressed.emit()


func _get_message(station: LostAndFound) -> String:
	return (station.get_node("%MessageLabel") as Label).text


func _get_all_records() -> Array[LostAndFoundRecordResource]:
	return _debug.genuine_records + _debug.planted_fake_records
