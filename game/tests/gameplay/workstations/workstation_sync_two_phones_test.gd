extends GdUnitTestSuite

## Tests the workstation sync between a host phone and a guest phone connected over localhost.
## Each phone has its own scene branch and its own connection, as two real games would.

const HOST_PLAYER := &"player_host"
const GUEST_PLAYER := &"player_guest"
const POST_ID := &"post_1"
const PISONET_EAST := &"pisonet_east"
const PISONET_WEST := &"pisonet_west"
const PRINT_SHOP := &"print_shop"
const BOX_A := &"box_a"
const FIRST_PORT := 42710
const PORT_TRIES := 20
const TIMEOUT_MS := 2000
# Long enough for a wrong message to arrive over localhost.
const SETTLE_MS := 100

var _state: WorkstationState
var _host: Phone
var _guest: Phone
var _port: int


func before_test() -> void:
	var post := PostResource.new()
	post.id = POST_ID
	post.factuality = PostResource.Factuality.FALSE
	_state = WorkstationState.new([post])
	var pisonet := _create_resource(&"pisonet", WorkstationResource.PowerBehavior.BATTERY_POWERED)
	_state.register_workstation(PISONET_EAST, pisonet)
	_state.register_workstation(PISONET_WEST, pisonet)
	_state.register_workstation(
		PRINT_SHOP, _create_resource(PRINT_SHOP, WorkstationResource.PowerBehavior.REQUIRES_POWER)
	)

	_host = _create_phone("HostPhone")
	_guest = _create_phone("GuestPhone")
	_host.sync.setup_host(_state, _find_role, Callable(), [BOX_A], Callable(), _find_player_id)
	assert_int(_start_server()).is_equal(OK)
	await _connect_guest()


func after_test() -> void:
	for phone: Phone in [_guest, _host]:
		var path := phone.root.get_path()
		phone.api.multiplayer_peer.close()
		phone.root.free()
		get_tree().set_multiplayer(null, path)


func test_request_check_from_guest_opens_only_the_guest_phone() -> void:
	_guest.at(PISONET_EAST).request_check(POST_ID)

	await _wait_until(func() -> bool: return _guest.at(PISONET_EAST).opened_count == 1)
	await _settle()

	assert_int(_guest.at(PISONET_EAST).opened_count).is_equal(1)
	assert_int(_host.at(PISONET_EAST).opened_count).is_equal(0)


func test_finished_record_reaches_only_the_player_who_checked() -> void:
	await _reveal_record(_guest, PISONET_EAST)
	await _settle()

	assert_int(_guest.get_phase(PISONET_EAST)).is_equal(
		WorkstationInvestigation.Phase.RECORD_REVEALED
	)
	assert_int(_host.at(PISONET_EAST).shown_count).is_equal(0)


func test_verdict_result_reaches_only_the_player_who_gave_it() -> void:
	await _reveal_record(_host, PISONET_EAST)
	await _reveal_record(_guest, PISONET_EAST)

	_guest.at(PISONET_EAST).give_verdict(VerdictState.Verdict.REPORT)
	await _wait_until(func() -> bool: return _guest.at(PISONET_EAST).verdict_results.size() == 1)
	await _settle()

	assert_array(_guest.at(PISONET_EAST).verdict_results).is_equal(
		[[VerdictState.Verdict.REPORT, true, false]]
	)
	assert_array(_host.at(PISONET_EAST).verdict_results).is_empty()


func test_double_tap_on_a_verdict_sends_only_the_first() -> void:
	await _reveal_record(_guest, PISONET_EAST)

	_guest.at(PISONET_EAST).give_verdict(VerdictState.Verdict.REPORT)
	_guest.at(PISONET_EAST).give_verdict(VerdictState.Verdict.SHARE)
	await _wait_until(func() -> bool: return _guest.at(PISONET_EAST).verdict_results.size() == 1)
	await _settle()

	assert_array(_guest.at(PISONET_EAST).verdict_results).is_equal(
		[[VerdictState.Verdict.REPORT, true, false]]
	)
	assert_int(_guest.at(PISONET_EAST).closed_count).is_equal(0)


func test_close_works_while_waiting_for_a_reply() -> void:
	await _reveal_record(_guest, PISONET_EAST)

	_guest.at(PISONET_EAST).request_tear()
	_guest.at(PISONET_EAST).cancel_check()
	await _wait_until(func() -> bool: return _guest.at(PISONET_EAST).closed_count == 1)

	assert_int(_guest.at(PISONET_EAST).closed_count).is_equal(1)


func test_verdict_sent_after_close_counts_but_does_not_reopen_the_workstation() -> void:
	await _reveal_record(_guest, PISONET_EAST)
	var closed_post_ids: Array[StringName] = []
	_guest.sync.post_closed.connect(
		func(post_id: StringName) -> void: closed_post_ids.append(post_id)
	)

	_guest.at(PISONET_EAST).cancel_check()
	_guest.at(PISONET_EAST).give_verdict(VerdictState.Verdict.REPORT)
	await _wait_until(func() -> bool: return not closed_post_ids.is_empty())

	assert_array(closed_post_ids).contains_exactly([POST_ID])
	assert_int(_guest.at(PISONET_EAST).closed_count).is_equal(1)
	assert_array(_guest.at(PISONET_EAST).verdict_results).is_empty()
	assert_bool(_state.get_verdict_state().is_post_closed(GUEST_PLAYER, POST_ID)).is_true()


func test_verdict_sent_as_a_meeting_starts_does_not_block_the_next_check() -> void:
	await _reveal_record(_guest, PISONET_EAST)
	_host.sync.set_meeting_active(true)
	_guest.at(PISONET_EAST).give_verdict(VerdictState.Verdict.SHARE)
	await _settle()
	_host.sync.set_meeting_active(false)

	_guest.at(PISONET_EAST).request_check(POST_ID)
	await _wait_until(func() -> bool: return _guest.at(PISONET_EAST).shown_count == 2)

	assert_int(_guest.at(PISONET_EAST).shown_count).is_equal(2)
	assert_array(_guest.at(PISONET_EAST).verdict_results).is_empty()


func test_losing_the_host_ends_the_wait() -> void:
	_guest.at(PISONET_EAST).request_check(POST_ID)
	_host.api.multiplayer_peer.close()
	await _wait_until(func() -> bool: return not _guest.sync._is_waiting_for_reply)

	assert_bool(_guest.sync._is_waiting_for_reply).is_false()


func test_request_tear_updates_every_phone_viewing_that_record() -> void:
	_plant_fake(&"pisonet")
	await _reveal_record(_host, PISONET_EAST, false)
	await _reveal_record(_guest, PISONET_WEST, false)

	_guest.at(PISONET_WEST).request_tear()
	var torn := WorkstationInvestigation.Phase.RECORD_TORN
	await _wait_until(func() -> bool: return _guest.get_phase(PISONET_WEST) == torn)

	assert_int(_guest.get_phase(PISONET_WEST)).is_equal(torn)
	assert_int(_host.get_phase(PISONET_EAST)).is_equal(torn)


func test_tear_by_another_player_does_not_end_the_wait_for_a_reply() -> void:
	_plant_fake(&"pisonet")
	await _reveal_record(_host, PISONET_EAST, false)
	await _reveal_record(_guest, PISONET_WEST, false)
	_guest.sync._is_waiting_for_reply = true

	_host.at(PISONET_EAST).request_tear()
	var torn := WorkstationInvestigation.Phase.RECORD_TORN
	await _wait_until(func() -> bool: return _guest.get_phase(PISONET_WEST) == torn)

	assert_int(_guest.get_phase(PISONET_WEST)).is_equal(torn)
	assert_bool(_guest.sync._is_waiting_for_reply).is_true()
	assert_bool(_host.sync._is_waiting_for_reply).is_false()


func test_request_tear_does_not_reopen_a_closed_workstation() -> void:
	_plant_fake(&"pisonet")
	await _reveal_record(_guest, PISONET_WEST, false)
	_guest.at(PISONET_WEST).cancel_check()
	await _wait_until(func() -> bool: return _guest.at(PISONET_WEST).closed_count == 1)
	await _reveal_record(_host, PISONET_EAST, false)

	_host.at(PISONET_EAST).request_tear()
	await _settle()

	assert_int(_guest.at(PISONET_WEST).shown_count).is_equal(1)


func test_brownout_reaches_every_phone_and_stops_the_guest_minigame() -> void:
	_guest.at(PRINT_SHOP).request_check(POST_ID)
	await _wait_until(func() -> bool: return _guest.at(PRINT_SHOP).opened_count == 1)

	_host.sync.request_brownout.rpc_id(1, BOX_A)
	await _wait_until(func() -> bool: return _guest.sync.is_power_out)

	assert_bool(_guest.sync.is_power_out).is_true()
	assert_bool(_host.sync.is_power_out).is_true()
	assert_int(_guest.at(PRINT_SHOP).closed_count).is_equal(1)


func test_request_brownout_from_a_citizen_phone_is_ignored() -> void:
	_guest.sync.request_brownout.rpc_id(1, BOX_A)
	await _settle()

	assert_bool(_state.get_brownout_state().is_active()).is_false()


func test_meeting_closes_the_guest_workstation() -> void:
	await _reveal_record(_guest, PISONET_EAST)

	_host.sync.set_meeting_active(true)
	await _wait_until(func() -> bool: return _guest.at(PISONET_EAST).closed_count == 1)

	assert_int(_guest.at(PISONET_EAST).closed_count).is_equal(1)
	assert_object(_state.get_investigation(GUEST_PLAYER)).is_not_null()


func test_rejoined_guest_learns_the_power_is_out_and_keeps_the_result() -> void:
	await _reveal_record(_guest, PISONET_EAST)
	_host.api.multiplayer_peer.disconnect_peer(_guest.api.get_unique_id())
	await _wait_until(func() -> bool: return _guest.at(PISONET_EAST).closed_count == 1)
	assert_int(_guest.at(PISONET_EAST).closed_count).is_equal(1)
	_host.sync.request_brownout.rpc_id(1, BOX_A)

	await _connect_guest()
	assert_bool(_guest.sync.is_power_out).is_false()
	_guest.sync.request_power_state.rpc_id(1)
	await _wait_until(func() -> bool: return _guest.sync.is_power_out)
	assert_bool(_guest.sync.is_power_out).is_true()

	_guest.at(PISONET_EAST).request_check(POST_ID)
	await _wait_until(func() -> bool: return _guest.at(PISONET_EAST).shown_count == 2)
	assert_int(_guest.at(PISONET_EAST).shown_count).is_equal(2)


func _find_role(player_id: StringName) -> RoleRules.Role:
	return RoleRules.Role.PEDDLER if player_id == HOST_PLAYER else RoleRules.Role.CITIZEN


func _find_player_id(peer_id: int) -> StringName:
	return HOST_PLAYER if peer_id == 1 else GUEST_PLAYER


func _create_resource(
	workstation_id: StringName, power_behavior: WorkstationResource.PowerBehavior
) -> WorkstationResource:
	var resource := WorkstationResource.new()
	resource.workstation_id = workstation_id
	resource.power_behavior = power_behavior
	return resource


func _create_phone(phone_name: String) -> Phone:
	var phone := Phone.new()
	phone.root = Node.new()
	phone.root.name = phone_name
	add_child(phone.root)
	phone.api = SceneMultiplayer.new()
	get_tree().set_multiplayer(phone.api, phone.root.get_path())
	phone.sync = WorkstationSync.new()
	phone.sync.name = "WorkstationSync"
	phone.root.add_child(phone.sync)
	for physical_id: StringName in [PISONET_EAST, PISONET_WEST, PRINT_SHOP]:
		var workstation := TestWorkstation.new()
		workstation.physical_id = physical_id
		phone.root.add_child(workstation)
		phone.sync.register_workstation(workstation)
		phone.workstations[physical_id] = workstation
	return phone


func _start_server() -> Error:
	for offset: int in range(PORT_TRIES):
		var peer := ENetMultiplayerPeer.new()
		if peer.create_server(FIRST_PORT + offset) == OK:
			_port = FIRST_PORT + offset
			_host.api.multiplayer_peer = peer
			return OK
	return ERR_CANT_CREATE


func _connect_guest() -> void:
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", _port)
	_guest.api.multiplayer_peer = peer
	await _wait_until(
		func() -> bool:
			return (
				peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
				and _host.api.get_peers().size() == 1
			)
	)
	assert_int(_host.api.get_peers().size()).is_equal(1)


func _plant_fake(workstation_id: StringName) -> void:
	_state.get_record_state().plant_fake(workstation_id, POST_ID, TestRecord.new())


func _reveal_record(phone: Phone, physical_id: StringName, needs_fake: bool = true) -> void:
	if needs_fake:
		_plant_fake(_state.get_workstation_resource(physical_id).workstation_id)
	var workstation := phone.at(physical_id)
	workstation.request_check(POST_ID)
	await _wait_until(func() -> bool: return workstation.opened_count == 1)
	workstation.finish_activity()
	await _wait_until(func() -> bool: return workstation.shown_count == 1)


func _wait_until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _settle() -> void:
	await await_millis(SETTLE_MS)


class Phone:
	var root: Node
	var api: SceneMultiplayer
	var sync: WorkstationSync
	var workstations: Dictionary[StringName, TestWorkstation] = {}

	func at(physical_id: StringName) -> TestWorkstation:
		return workstations[physical_id]

	func get_phase(physical_id: StringName) -> int:
		return at(physical_id).shown_investigation.get("phase", -1)


class TestWorkstation:
	extends Workstation

	var opened_count: int = 0
	var closed_count: int = 0
	var shown_count: int = 0
	var shown_investigation: Dictionary = {}
	# Each one is [verdict, is_correct, is_voted_out].
	var verdict_results: Array[Array] = []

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

	func show_refusal(_message: String) -> void:
		pass


class TestRecord:
	extends WorkstationRecordResource
