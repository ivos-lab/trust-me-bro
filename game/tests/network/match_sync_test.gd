# gdlint: disable=max-public-methods
extends GdUnitTestSuite

## Tests for MatchSync host clock ownership, pause revisions, and handover takeover.
## One behaviour per test means more test methods than gdlint's 20 public method limit.

# MatchSync runs on a test node with no network peer, so multiplayer.is_server() is true: it plays
# the host. The RPC entry points are called directly to play a phone that hears from the host.

const FOUR_MINUTES_SEC := 240
const PART_WAY_SEC := 90
const PAUSED_REVISION := 3
const UNUSED_PORT := 42999


# Tests that give the test node a different network peer put the default one back.
func after_test() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func test_start_match_host_starts_the_clock_for_four_minutes() -> void:
	var sync: MatchSync = _create_sync(auto_free(StubTransport.new()))

	sync.start_match()

	var clock: Timer = sync._timer
	assert_bool(clock.is_stopped()).is_false()
	assert_bool(clock.one_shot).is_true()
	assert_float(clock.wait_time).is_equal(MatchTimerRules.MATCH_DURATION_SEC)
	assert_int(sync.get_seconds_left()).is_equal(FOUR_MINUTES_SEC)
	assert_bool(sync.is_timer_paused()).is_false()


func test_start_match_tells_the_screen_the_whole_match_is_left() -> void:
	var sync: MatchSync = _create_sync(auto_free(StubTransport.new()))
	var shown: Array = _record_time_changes(sync)

	sync.start_match()

	assert_array(shown).contains_exactly([[FOUR_MINUTES_SEC, false]])


func test_process_second_changed_tells_the_screen_once() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	var shown: Array = _record_time_changes(sync)
	sync._timer.start(3.5)

	sync._process(0.0)
	sync._process(0.0)

	assert_array(shown).contains_exactly([[4, false]])
	assert_int(sync.get_seconds_left()).is_equal(4)


func test_process_same_second_tells_nobody() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	var shown: Array = _record_time_changes(sync)

	sync._process(0.0)

	assert_array(shown).is_empty()


func test_process_paused_clock_tells_nobody() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	sync.pause_timer()
	var shown: Array = _record_time_changes(sync)
	sync._timer.start(3.5)

	sync._process(0.0)

	assert_array(shown).is_empty()


func test_pause_timer_host_stops_the_clock_and_tells_the_screen() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	var shown: Array = _record_time_changes(sync)

	sync.pause_timer()

	assert_bool(sync._timer.paused).is_true()
	assert_bool(sync.is_timer_paused()).is_true()
	assert_array(shown).contains_exactly([[FOUR_MINUTES_SEC, true]])


func test_pause_timer_twice_tells_the_screen_once() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	sync.pause_timer()
	var shown: Array = _record_time_changes(sync)

	sync.pause_timer()

	assert_array(shown).is_empty()


func test_resume_timer_after_pause_runs_the_clock_again() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	sync.pause_timer()
	var shown: Array = _record_time_changes(sync)

	sync.resume_timer()

	assert_bool(sync._timer.paused).is_false()
	assert_bool(sync.is_timer_paused()).is_false()
	assert_array(shown).contains_exactly([[FOUR_MINUTES_SEC, false]])


func test_resume_timer_without_pause_changes_nothing() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	var shown: Array = _record_time_changes(sync)

	sync.resume_timer()

	assert_array(shown).is_empty()


func test_request_debug_meeting_toggle_admitted_player_pauses_then_resumes() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))

	sync.request_debug_meeting_toggle()
	assert_bool(sync.is_timer_paused()).is_true()

	sync.request_debug_meeting_toggle()
	assert_bool(sync.is_timer_paused()).is_false()


func test_request_debug_meeting_toggle_unadmitted_peer_changes_nothing() -> void:
	var transport: StubTransport = auto_free(StubTransport.new())
	transport.admitted_player_id = &""
	var sync: MatchSync = _create_started_sync(transport)

	sync.request_debug_meeting_toggle()

	assert_bool(sync.is_timer_paused()).is_false()


func test_timeout_host_asks_the_transport_to_end_with_time_up() -> void:
	var transport: StubTransport = auto_free(StubTransport.new())
	var sync: MatchSync = _create_started_sync(transport)

	sync._timer.timeout.emit()

	assert_array(transport.ended_reasons).contains_exactly([LobbyRules.END_REASON_TIME_UP])


func test_timeout_after_clear_does_not_end_the_match() -> void:
	var transport: StubTransport = auto_free(StubTransport.new())
	var sync: MatchSync = _create_started_sync(transport)
	sync.clear()

	sync._timer.timeout.emit()

	assert_array(transport.ended_reasons).is_empty()


func test_clear_stops_the_clock_and_ignores_late_time_updates() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	var shown: Array = _record_time_changes(sync)

	sync.clear()
	sync.sync_time_left(PART_WAY_SEC, false, 0)

	assert_bool(sync._timer.is_stopped()).is_true()
	assert_array(shown).is_empty()


func test_sync_time_left_current_revision_shows_the_new_second() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	var shown: Array = _record_time_changes(sync)

	sync.sync_time_left(PART_WAY_SEC, false, 0)

	assert_int(sync.get_seconds_left()).is_equal(PART_WAY_SEC)
	assert_array(shown).contains_exactly([[PART_WAY_SEC, false]])


func test_sync_time_left_same_second_again_tells_nobody() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	sync.sync_time_left(PART_WAY_SEC, false, 0)
	var shown: Array = _record_time_changes(sync)

	sync.sync_time_left(PART_WAY_SEC, false, 0)

	assert_array(shown).is_empty()


func test_sync_time_left_after_a_newer_pause_is_ignored() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	sync.notify_pause_changed(PART_WAY_SEC, true, PAUSED_REVISION)
	var shown: Array = _record_time_changes(sync)

	sync.sync_time_left(PART_WAY_SEC - 1, false, PAUSED_REVISION - 1)

	assert_int(sync.get_seconds_left()).is_equal(PART_WAY_SEC)
	assert_bool(sync.is_timer_paused()).is_true()
	assert_array(shown).is_empty()


func test_notify_pause_changed_newer_revision_shows_the_pause() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	var shown: Array = _record_time_changes(sync)

	sync.notify_pause_changed(PART_WAY_SEC, true, PAUSED_REVISION)

	assert_bool(sync.is_timer_paused()).is_true()
	assert_array(shown).contains_exactly([[PART_WAY_SEC, true]])


func test_notify_pause_changed_older_revision_is_ignored() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	sync.notify_pause_changed(PART_WAY_SEC, true, PAUSED_REVISION)

	sync.notify_pause_changed(FOUR_MINUTES_SEC, false, PAUSED_REVISION - 1)

	assert_bool(sync.is_timer_paused()).is_true()
	assert_int(sync.get_seconds_left()).is_equal(PART_WAY_SEC)


func test_sync_time_left_seconds_outside_the_match_are_clamped() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))

	sync.sync_time_left(FOUR_MINUTES_SEC * 10, false, 0)
	assert_int(sync.get_seconds_left()).is_equal(FOUR_MINUTES_SEC)

	sync.sync_time_left(-5, false, 0)
	assert_int(sync.get_seconds_left()).is_equal(0)


func test_connected_to_server_phone_hears_the_new_host_from_its_first_update() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	sync.notify_pause_changed(PART_WAY_SEC, true, PAUSED_REVISION)

	sync.multiplayer.connected_to_server.emit()
	sync.sync_time_left(PART_WAY_SEC - 1, false, 0)

	assert_int(sync.get_seconds_left()).is_equal(PART_WAY_SEC - 1)
	assert_bool(sync.is_timer_paused()).is_false()


func test_take_over_clock_starts_from_the_last_time_the_phone_heard() -> void:
	var sync: MatchSync = _create_phone_that_only_listens(auto_free(StubTransport.new()))
	sync.sync_time_left(PART_WAY_SEC, false, 0)

	sync.take_over_clock()

	assert_bool(sync._timer.is_stopped()).is_false()
	assert_bool(sync._timer.paused).is_false()
	assert_float(sync._timer.time_left).is_equal_approx(float(PART_WAY_SEC), 0.1)


func test_take_over_clock_during_a_meeting_stays_paused() -> void:
	var sync: MatchSync = _create_phone_that_only_listens(auto_free(StubTransport.new()))
	sync.notify_pause_changed(PART_WAY_SEC, true, PAUSED_REVISION)

	sync.take_over_clock()

	assert_bool(sync._timer.paused).is_true()
	assert_float(sync._timer.time_left).is_equal_approx(float(PART_WAY_SEC), 0.1)


func test_take_over_clock_new_host_ends_the_match_at_time_up() -> void:
	var transport: StubTransport = auto_free(StubTransport.new())
	var sync: MatchSync = _create_phone_that_only_listens(transport)
	sync.take_over_clock()

	sync._timer.timeout.emit()

	assert_array(transport.ended_reasons).contains_exactly([LobbyRules.END_REASON_TIME_UP])


func test_take_over_clock_no_time_left_ends_the_match() -> void:
	var transport: StubTransport = auto_free(StubTransport.new())
	var sync: MatchSync = _create_phone_that_only_listens(transport)
	sync.sync_time_left(0, false, 0)

	sync.take_over_clock()

	assert_array(transport.ended_reasons).contains_exactly([LobbyRules.END_REASON_TIME_UP])


func test_take_over_clock_without_a_match_does_nothing() -> void:
	var sync: MatchSync = _create_sync(auto_free(StubTransport.new()))

	sync.take_over_clock()

	assert_bool(sync._timer.is_stopped()).is_true()


func test_start_match_phone_that_joined_does_not_start_the_clock() -> void:
	var sync: MatchSync = _create_sync(auto_free(StubTransport.new()))
	_become_client()

	sync.start_match()

	assert_bool(sync._timer.is_stopped()).is_true()
	assert_int(sync.get_seconds_left()).is_equal(FOUR_MINUTES_SEC)


func test_process_phone_without_a_peer_stops_the_clock() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	multiplayer.multiplayer_peer = null

	sync._process(0.0)

	assert_bool(sync._timer.is_stopped()).is_true()


func test_process_phone_that_rejoined_as_a_client_stops_the_clock() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	_become_client()

	sync._process(0.0)

	assert_bool(sync._timer.is_stopped()).is_true()


func test_process_phone_that_stopped_hosting_in_a_meeting_stops_the_clock() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	sync.pause_timer()
	multiplayer.multiplayer_peer = null

	sync._process(0.0)

	assert_bool(sync._timer.is_stopped()).is_true()


func test_timeout_phone_that_stopped_hosting_does_not_end_the_match() -> void:
	var transport: StubTransport = auto_free(StubTransport.new())
	var sync: MatchSync = _create_started_sync(transport)
	multiplayer.multiplayer_peer = null

	sync._timer.timeout.emit()

	assert_array(transport.ended_reasons).is_empty()


func test_timeout_phone_that_joined_does_not_end_the_match() -> void:
	var transport: StubTransport = auto_free(StubTransport.new())
	var sync: MatchSync = _create_started_sync(transport)
	_become_client()

	sync._timer.timeout.emit()

	assert_array(transport.ended_reasons).is_empty()


func test_toggle_debug_meeting_without_a_peer_does_nothing() -> void:
	var sync: MatchSync = _create_started_sync(auto_free(StubTransport.new()))
	multiplayer.multiplayer_peer = null

	sync.toggle_debug_meeting()

	assert_bool(sync.is_timer_paused()).is_false()


func _create_sync(transport: StubTransport) -> MatchSync:
	var sync: MatchSync = auto_free(MatchSync.new())
	add_child(sync)
	sync.setup(transport)
	return sync


func _create_started_sync(transport: StubTransport) -> MatchSync:
	var sync: MatchSync = _create_sync(transport)
	sync.start_match()
	return sync


# A joined phone never starts the clock; the test node has no peer, so this stops it by hand.
func _create_phone_that_only_listens(transport: StubTransport) -> MatchSync:
	var sync: MatchSync = _create_started_sync(transport)
	sync._timer.stop()
	return sync


# The test node has no peer of its own, so this gives it the one a joined phone has.
func _become_client() -> void:
	var client := ENetMultiplayerPeer.new()
	client.create_client("127.0.0.1", UNUSED_PORT)
	multiplayer.multiplayer_peer = client


func _record_time_changes(sync: MatchSync) -> Array:
	var shown: Array = []
	sync.time_changed.connect(
		func(seconds: int, paused: bool) -> void: shown.append([seconds, paused])
	)
	return shown


## Records the reasons it was asked to end a match with. Nothing else is needed here.
class StubTransport:
	extends NetworkTransport
	var admitted_player_id := &"player_test"
	var ended_reasons: Array[StringName] = []

	func end_match(reason: StringName) -> void:
		ended_reasons.append(reason)

	func create_lobby(_local_player_id: StringName, _display_name: String) -> void:
		pass

	func join_lobby(
		_local_player_id: StringName, _lobby_code: String, _display_name: String
	) -> void:
		pass

	func get_player_id(_peer_id: int) -> StringName:
		return admitted_player_id

	func get_player(player_id: StringName) -> PlayerInfo:
		return PlayerInfo.new(player_id, "Mia") if not player_id.is_empty() else null

	func select_color(_color_id: StringName) -> void:
		pass

	func send_character_position(_position: Vector2) -> void:
		pass

	func leave_lobby() -> void:
		pass

	func start_match() -> void:
		pass
