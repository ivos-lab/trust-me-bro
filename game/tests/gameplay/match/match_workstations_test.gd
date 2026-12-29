# gdlint: disable=max-public-methods
extends GdUnitTestSuite

## Tests that a match passes its posts, records, meetings and roster to the workstations.

const POST_LIST_SCENE := preload("res://gameplay/workstations/post_list.tscn")
const PLAYER_ID := &"player_ana"
const LANDED_POST_ID := &"post_1"
const WAITING_POST_ID := &"post_2"
const WORKSTATION_ID := &"pisonet"
const RECORD_ID := &"pisonet_001"
const FAKE_ID := &"pisonet_002"

var _feed_sync: FeedSync
var _match_workstations: MatchWorkstations
var _workstation: TestWorkstation
var _posts: Array[PostResource] = []
var _records: Array[WorkstationRecordResource] = []
var _fake_records: Array[WorkstationRecordResource] = []


func before_test() -> void:
	_posts = [_create_post(LANDED_POST_ID), _create_post(WAITING_POST_ID)]
	_records = [_create_record(RECORD_ID)]
	_fake_records = [_create_record(FAKE_ID)]
	_feed_sync = auto_free(FeedSync.new())
	add_child(_feed_sync)
	_match_workstations = _create_match_workstations()
	_workstation = _add_level_with_workstation(_match_workstations)


func test_landed_post_can_be_picked_and_checked() -> void:
	_start_host()
	_land_post(_posts[0])

	assert_array(_workstation.get_option_ids()).contains_exactly([LANDED_POST_ID])
	_workstation.request_check(LANDED_POST_ID)
	_workstation.finish_activity()

	assert_int(_workstation.shown_investigation["phase"]).is_equal(
		WorkstationInvestigation.Phase.RECORD_REVEALED
	)
	assert_that(_workstation.shown_investigation["record"]["id"]).is_equal(RECORD_ID)


func test_post_that_has_not_landed_is_refused() -> void:
	_start_host()

	_workstation.request_check(WAITING_POST_ID)

	assert_int(_workstation.opened_count).is_equal(0)
	assert_int(_workstation.refused_count).is_equal(1)


func test_fake_record_nobody_planted_is_never_found() -> void:
	_records = []
	_start_host()

	_finish_check()

	assert_int(_workstation.shown_investigation["phase"]).is_equal(
		WorkstationInvestigation.Phase.NOTHING
	)


func test_workstation_without_a_resource_reports_an_error() -> void:
	_workstation.resource = null

	await assert_error(_start_host).is_push_error(
		MatchWorkstations.REGISTER_ERROR % _workstation.physical_id
	)


func test_post_leaves_the_list_after_a_verdict() -> void:
	_start_host()
	_land_post(_posts[1])
	_finish_check()

	_workstation.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(_workstation.get_option_ids()).contains_exactly([WAITING_POST_ID])


func test_refused_verdict_keeps_the_post_in_the_list() -> void:
	_records = []
	_start_host()
	_finish_check()

	_workstation.give_verdict(VerdictState.Verdict.SHARE)

	assert_int(_workstation.refused_count).is_equal(1)
	assert_array(_workstation.get_option_ids()).contains_exactly([LANDED_POST_ID])


func test_post_leaves_the_list_when_the_host_says_it_is_closed() -> void:
	_start_host()
	_finish_check()
	_workstation.give_verdict(VerdictState.Verdict.SHARE)
	_match_workstations._closed_post_ids = []
	_match_workstations._refresh_post_options()

	_workstation.request_check(LANDED_POST_ID)

	assert_int(_workstation.refused_count).is_equal(1)
	assert_array(_workstation.get_option_ids()).is_empty()


func test_counted_verdict_says_how_many_workstations_were_checked() -> void:
	var print_shop := _add_level_with_workstation(_match_workstations, &"print_shop")
	_records.append(_create_record(&"print_shop_001", &"print_shop"))
	var counted: Array[Array] = _collect_counted_verdicts()
	_start_host()
	_set_role(RoleRules.Role.CITIZEN)
	_finish_check()
	print_shop.request_check(LANDED_POST_ID)
	print_shop.finish_activity()

	print_shop.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(counted).contains_exactly([[VerdictState.Verdict.SHARE, true, 2]])


# A smaller gain would tell the player that one record was fake.
func test_fake_record_counts_as_a_checked_workstation() -> void:
	var print_shop := _add_level_with_workstation(_match_workstations, &"print_shop")
	_records.append(_create_record(&"print_shop_001", &"print_shop"))
	var counted: Array[Array] = _collect_counted_verdicts()
	_start_host()
	_set_role(RoleRules.Role.CITIZEN)
	_match_workstations._state.get_record_state().plant_fake(
		WORKSTATION_ID, LANDED_POST_ID, _fake_records[0]
	)
	_finish_check()
	assert_that(_workstation.shown_investigation["record"]["id"]).is_equal(FAKE_ID)
	print_shop.request_check(LANDED_POST_ID)
	print_shop.finish_activity()

	print_shop.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(counted).contains_exactly([[VerdictState.Verdict.SHARE, true, 2]])


func test_nothing_here_is_not_a_checked_workstation() -> void:
	var print_shop := _add_level_with_workstation(_match_workstations, &"print_shop")
	var counted: Array[Array] = _collect_counted_verdicts()
	_start_host()
	_set_role(RoleRules.Role.CITIZEN)
	_land_post(_posts[0])
	print_shop.request_check(LANDED_POST_ID)
	print_shop.finish_activity()
	_finish_check()

	_workstation.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(counted).contains_exactly([[VerdictState.Verdict.SHARE, true, 1]])


func test_peddler_verdict_is_not_counted() -> void:
	var counted: Array[Array] = _collect_counted_verdicts()
	_start_host()
	_set_role(RoleRules.Role.PEDDLER)
	_finish_check()

	_workstation.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(counted).is_empty()


func test_meeting_closes_the_workstation() -> void:
	_start_host()
	_land_post(_posts[0])
	_workstation.request_check(LANDED_POST_ID)

	_match_workstations.set_meeting_active(true)

	assert_int(_workstation.closed_count).is_equal(1)


func test_player_who_left_for_good_loses_the_result() -> void:
	_start_host()
	_finish_check()
	var lobby := LobbyState.new()
	lobby.players.append(
		PlayerInfo.new(PLAYER_ID, "Ana", false, &"", PlayerInfo.ConnectionState.OUT)
	)

	_match_workstations.update_roster(lobby)

	assert_dict(_get_backed_up_investigations(_match_workstations)).is_empty()


func test_take_over_host_goes_on_with_the_finished_result() -> void:
	_start_host()
	_finish_check()
	var backup := _match_workstations.create_backup()
	var new_host := _create_match_workstations()
	var new_workstation := _add_level_with_workstation(new_host)

	new_host.take_over_host(_posts, _records, _fake_records, false, backup)
	_use_test_player(new_host)
	new_workstation.request_check(LANDED_POST_ID)

	assert_int(new_workstation.opened_count).is_equal(0)
	assert_that(new_workstation.shown_investigation["record"]["id"]).is_equal(RECORD_ID)


func test_take_over_host_keeps_a_planted_fake() -> void:
	_start_host()
	_land_post(_posts[0])
	_match_workstations._state.get_record_state().plant_fake(
		WORKSTATION_ID, LANDED_POST_ID, _fake_records[0]
	)
	var new_host := _create_match_workstations()
	var new_workstation := _add_level_with_workstation(new_host)

	new_host.take_over_host(
		_posts, _records, _fake_records, false, _match_workstations.create_backup()
	)
	_use_test_player(new_host)
	new_workstation.request_check(LANDED_POST_ID)
	new_workstation.finish_activity()

	assert_that(new_workstation.shown_investigation["record"]["id"]).is_equal(FAKE_ID)


func test_take_over_host_during_a_meeting_refuses_checks_until_it_ends() -> void:
	_land_post(_posts[0])
	_match_workstations.take_over_host(_posts, _records, _fake_records, true, {})
	_use_test_player(_match_workstations)

	_workstation.request_check(LANDED_POST_ID)
	assert_int(_workstation.opened_count).is_equal(0)

	_match_workstations.set_meeting_active(false)
	_workstation.request_check(LANDED_POST_ID)
	assert_int(_workstation.opened_count).is_equal(1)


func test_rejoin_as_client_forgets_the_host_data() -> void:
	_start_host()
	_finish_check()

	_match_workstations.rejoin_as_client()

	assert_dict(_match_workstations.create_backup()).is_empty()
	assert_int(_workstation.closed_count).is_equal(1)


func test_open_check_skips_post_list_when_carrying_an_open_post() -> void:
	var post_list := _attach_post_list(_workstation)
	_start_host()
	_land_post(_posts[0])
	_match_workstations.set_carried_post_id(LANDED_POST_ID)

	_workstation.open_check()

	assert_bool(post_list.visible).is_false()
	assert_int(_workstation.opened_count).is_equal(1)


func test_open_check_opens_post_list_when_empty_handed() -> void:
	var post_list := _attach_post_list(_workstation)
	_start_host()
	_land_post(_posts[0])

	_workstation.open_check()

	assert_bool(post_list.visible).is_true()
	assert_int(_workstation.opened_count).is_equal(0)


func test_open_check_opens_post_list_when_carried_post_is_closed() -> void:
	var post_list := _attach_post_list(_workstation)
	_start_host()
	_land_post(_posts[1])
	_match_workstations.set_carried_post_id(LANDED_POST_ID)
	_finish_check()
	_workstation.give_verdict(VerdictState.Verdict.SHARE)

	_workstation.open_check()

	assert_bool(post_list.visible).is_true()
	assert_int(_workstation.opened_count).is_equal(1)


func test_post_list_pick_emits_post_picked_from_list_and_requests_check() -> void:
	var post_list := _attach_post_list(_workstation)
	var picked: Array[StringName] = []
	_match_workstations.post_picked_from_list.connect(
		func(post_id: StringName) -> void: picked.append(post_id)
	)
	_start_host()
	_land_post(_posts[0])
	_workstation.open_check()

	var check_button: Button = post_list.get_node("%Rows").get_child(0).get_node("%CheckButton")
	check_button.pressed.emit()

	assert_array(picked).contains_exactly([LANDED_POST_ID])
	assert_int(_workstation.opened_count).is_equal(1)


func test_add_workstations_from_propagates_existing_carried_post_id() -> void:
	_match_workstations.set_carried_post_id(LANDED_POST_ID)

	var late_workstation := _add_level_with_workstation(_match_workstations, &"print_shop")

	assert_that(late_workstation.get_carried_post_id()).is_equal(LANDED_POST_ID)


func test_post_closed_emits_and_records_closed_post_on_verdict() -> void:
	var closed: Array[StringName] = []
	_match_workstations.post_closed.connect(
		func(post_id: StringName) -> void: closed.append(post_id)
	)
	_start_host()
	_finish_check()

	_workstation.give_verdict(VerdictState.Verdict.SHARE)

	assert_array(closed).contains_exactly([LANDED_POST_ID])
	assert_bool(_match_workstations.is_post_closed(LANDED_POST_ID)).is_true()
	assert_bool(_match_workstations.is_post_closed(WAITING_POST_ID)).is_false()
	assert_array(_match_workstations.get_closed_post_ids()).contains_exactly([LANDED_POST_ID])


func _start_host() -> void:
	_match_workstations.start_host(_posts, _records, _fake_records)
	_use_test_player(_match_workstations)


## NetworkManager admits nobody in a test, so requests need a player to come from.
func _use_test_player(match_workstations: MatchWorkstations) -> void:
	var sync: WorkstationSync = match_workstations.get_node("%WorkstationSync")
	sync._find_player_id = func(_peer_id: int) -> StringName: return PLAYER_ID


func _set_role(role: RoleRules.Role) -> void:
	var sync: WorkstationSync = _match_workstations.get_node("%WorkstationSync")
	sync._find_role = func(_player_id: StringName) -> RoleRules.Role: return role


func _collect_counted_verdicts() -> Array[Array]:
	var counted: Array[Array] = []
	_match_workstations.verdict_counted.connect(
		func(verdict: VerdictState.Verdict, is_correct: bool, workstations_checked: int) -> void:
			counted.append([verdict, is_correct, workstations_checked])
	)
	return counted


func _finish_check() -> void:
	_land_post(_posts[0])
	_workstation.request_check(LANDED_POST_ID)
	_workstation.finish_activity()


func _land_post(post: PostResource) -> void:
	_feed_sync.notify_post_landed(FeedPost.from_resource(post, 0.0).to_dict())


func _get_backed_up_investigations(match_workstations: MatchWorkstations) -> Dictionary:
	return match_workstations.create_backup()["investigation_by_player"]


func _create_match_workstations() -> MatchWorkstations:
	var match_workstations: MatchWorkstations = auto_free(MatchWorkstations.new())
	var sync := WorkstationSync.new()
	sync.name = "WorkstationSync"
	match_workstations.add_child(sync)
	sync.owner = match_workstations
	sync.unique_name_in_owner = true
	add_child(match_workstations)
	match_workstations.setup(_feed_sync)
	return match_workstations


func _attach_post_list(workstation: TestWorkstation) -> PostList:
	var post_list: PostList = POST_LIST_SCENE.instantiate()
	post_list.name = "PostList"
	workstation.add_child(post_list)
	post_list.owner = workstation
	post_list.unique_name_in_owner = true
	return post_list


func _add_level_with_workstation(
	match_workstations: MatchWorkstations, workstation_id := WORKSTATION_ID
) -> TestWorkstation:
	var level: Node = auto_free(Node.new())
	add_child(level)
	var workstation := TestWorkstation.new()
	workstation.physical_id = &"%s_east" % workstation_id
	workstation.resource = WorkstationResource.new()
	workstation.resource.workstation_id = workstation_id
	level.add_child(workstation)
	match_workstations.add_workstations_from(level)
	return workstation


func _create_post(post_id: StringName) -> PostResource:
	var post := PostResource.new()
	post.id = post_id
	post.source = "@source"
	post.text = "Text"
	post.factuality = PostResource.Factuality.TRUE
	return post


func _create_record(
	record_id: StringName, workstation_id := WORKSTATION_ID
) -> WorkstationRecordResource:
	var record := TestRecord.new()
	record.id = record_id
	record.workstation_id = workstation_id
	record.related_post_ids = [LANDED_POST_ID]
	return record


class TestWorkstation:
	extends Workstation

	var opened_count: int = 0
	var closed_count: int = 0
	var refused_count: int = 0
	var shown_investigation: Dictionary = {}

	func get_option_ids() -> Array[StringName]:
		var ids: Array[StringName] = []
		for option: PostOption in _post_options:
			ids.append(option.post.id)
		return ids

	func open_activity(_post_label: String) -> void:
		opened_count += 1

	func show_investigation(investigation_dict: Dictionary) -> void:
		shown_investigation = investigation_dict

	func show_verdict_result(
		_verdict: VerdictState.Verdict, _is_correct: bool, _is_voted_out: bool
	) -> void:
		pass

	func close_activity() -> void:
		closed_count += 1

	func show_refusal(_message: String) -> void:
		refused_count += 1


class TestRecord:
	extends WorkstationRecordResource
