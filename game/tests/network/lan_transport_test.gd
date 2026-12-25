extends GdUnitTestSuite

## Tests for LanTransport match-end and host-handover lifecycle behavior.
## Sets private state directly because a real host needs a network peer.

const HOST_ID := &"player_host"
const NEXT_HOST_ID := &"player_next"
const PLAYER_ID_FORMAT := "player_%d"
const PLAYER_NAME_FORMAT := "Player %d"
const HOST_NAME := "Host"
const FIXED_SEED := 1234


# Tests that start a real host change the shared multiplayer peer; later suites expect the default.
func after_test() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func test_end_match_host_with_phones_connected_ends_at_once() -> void:
	var transport: LanTransport = _create_host_in_match()
	var ended: Array = _record_match_ended(transport)

	transport.end_match(LobbyRules.END_REASON_TIME_UP)

	assert_array(ended).contains_exactly([LobbyRules.END_REASON_TIME_UP])


func test_end_match_new_host_before_first_rejoin_waits_for_a_phone() -> void:
	var transport: LanTransport = _create_host_in_match()
	transport._is_waiting_for_first_rejoin = true
	var ended: Array = _record_match_ended(transport)

	transport.end_match(LobbyRules.END_REASON_TIME_UP)

	assert_array(ended).is_empty()
	assert_object(transport._state).is_not_null()


func test_end_match_held_for_rejoin_after_a_phone_rejoined_ends_the_match() -> void:
	var transport: LanTransport = _create_host_in_match()
	transport._is_waiting_for_first_rejoin = true
	var ended: Array = _record_match_ended(transport)
	transport.end_match(LobbyRules.END_REASON_TIME_UP)

	transport._end_match_held_for_rejoin()

	assert_array(ended).contains_exactly([LobbyRules.END_REASON_TIME_UP])


func test_end_match_held_for_rejoin_nothing_held_does_nothing() -> void:
	var transport: LanTransport = _create_host_in_match()
	var ended: Array = _record_match_ended(transport)

	transport._end_match_held_for_rejoin()

	assert_array(ended).is_empty()


func test_cleanup_drops_an_end_that_was_held_for_a_rejoin() -> void:
	var transport: LanTransport = _create_host_in_match()
	transport._is_waiting_for_first_rejoin = true
	var ended: Array = _record_match_ended(transport)
	transport.end_match(LobbyRules.END_REASON_TIME_UP)

	transport._cleanup()
	transport._end_match_held_for_rejoin()

	assert_array(ended).is_empty()


func test_start_join_while_rejoining_accepts_numbered_display_name() -> void:
	var transport: LanTransport = auto_free(LanTransport.new())
	add_child(transport)
	transport._is_rejoining = true
	var failures: Array[String] = []
	transport.join_failed.connect(func(message: String) -> void: failures.append(message))

	transport._start_join(HOST_ID, "ABCDE", "hello (1)")

	assert_array(failures).is_empty()
	assert_str(transport._pending_name).is_equal("hello (1)")
	transport._cleanup()


## The match is already over when a phone takes over as host, so ending it must not break the
## host start that is still running.
# gdlint: disable=unused-argument
func test_try_start_host_server_match_over_on_takeover_ends_without_a_script_error(
	do_skip := not _is_enet_port_free(), skip_reason := "ENet port is in use"
) -> void:
	var transport: LanTransport = auto_free(LanTransport.new())
	add_child(transport)
	transport._local_id = NEXT_HOST_ID
	var ended: Array = _record_match_ended(transport)
	transport.became_host.connect(
		func() -> void: transport.end_match(LobbyRules.END_REASON_TIME_UP)
	)
	var state: LobbyState = _create_state_with_everyone_else_out()

	var is_started: bool = transport._try_start_host_server(state, {})

	assert_bool(is_started).is_true()
	assert_array(ended).contains_exactly([LobbyRules.END_REASON_TIME_UP])


func test_get_player_role_answers_only_on_the_host() -> void:
	var transport: LanTransport = _create_host_in_match()
	transport._match_roles = {NEXT_HOST_ID: RoleRules.Role.PEDDLER}

	assert_int(transport.get_player_role(NEXT_HOST_ID)).is_equal(RoleRules.Role.PEDDLER)
	assert_int(transport.get_player_role(&"player_unknown")).is_equal(RoleRules.Role.NONE)

	transport._is_host = false
	assert_int(transport.get_player_role(NEXT_HOST_ID)).is_equal(RoleRules.Role.NONE)


func test_get_next_host_peer_id_is_the_phone_with_the_role_backup() -> void:
	var transport: LanTransport = _create_host_in_match()
	assert_int(transport.get_next_host_peer_id()).is_equal(0)

	transport._peer_to_player = {1: HOST_ID, 7: NEXT_HOST_ID}
	transport._backup_holder = NEXT_HOST_ID
	assert_int(transport.get_next_host_peer_id()).is_equal(7)

	transport._peer_to_player.erase(7)
	assert_int(transport.get_next_host_peer_id()).is_equal(0)


func test_role_backup_stores_and_discards_situation_id() -> void:
	var transport: LanTransport = auto_free(LanTransport.new())
	add_child(transport)
	transport._is_host = false
	transport._is_joined = true
	var situation_id: StringName = SituationLoader.list_situation_ids(LanTransport.DEFAULT_TOPIC)[0]

	transport.sync_role_backup(
		{String(HOST_ID): int(RoleRules.Role.CITIZEN)}, LanTransport.DEFAULT_TOPIC, situation_id
	)

	assert_str(String(transport._situation_topic_backup)).is_equal(
		String(LanTransport.DEFAULT_TOPIC)
	)
	assert_str(String(transport._situation_id_backup)).is_equal(String(situation_id))

	transport.notify_role_backup_discarded()

	assert_dict(transport._role_backup).is_empty()
	assert_str(String(transport._situation_topic_backup)).is_empty()
	assert_str(String(transport._situation_id_backup)).is_empty()


func test_try_start_host_server_loads_backed_up_situation(
	do_skip := not _is_enet_port_free(), skip_reason := "ENet port is in use"
) -> void:
	var transport: LanTransport = auto_free(LanTransport.new())
	add_child(transport)
	transport._local_id = NEXT_HOST_ID
	var state: LobbyState = _create_state_in_match()
	var situation_id: StringName = SituationLoader.list_situation_ids(LanTransport.DEFAULT_TOPIC)[0]

	var is_started: bool = transport._try_start_host_server(
		state,
		{HOST_ID: RoleRules.Role.CITIZEN, NEXT_HOST_ID: RoleRules.Role.PEDDLER},
		LanTransport.DEFAULT_TOPIC,
		situation_id
	)

	assert_bool(is_started).is_true()
	assert_object(transport.get_host_situation()).is_not_null()
	assert_str(String(transport._situation_topic)).is_equal(String(LanTransport.DEFAULT_TOPIC))
	assert_str(String(transport._situation_id)).is_equal(String(situation_id))
	transport._cleanup()


# gdlint: enable=unused-argument
func _create_host_in_match() -> LanTransport:
	var transport: LanTransport = auto_free(LanTransport.new())
	add_child(transport)
	transport._is_host = true
	transport._is_joined = true
	transport._local_id = HOST_ID
	transport._state = _create_state_in_match()
	return transport


func _create_state_in_match() -> LobbyState:
	var rng := RandomNumberGenerator.new()
	rng.seed = FIXED_SEED
	var state: LobbyState = LobbyRules.create_lobby(HOST_ID, HOST_NAME, rng)
	LobbyRules.add_player(state, state.lobby_code, NEXT_HOST_ID, PLAYER_NAME_FORMAT % 1)
	for index: int in range(2, LobbyState.DEFAULT_MIN_PLAYERS):
		LobbyRules.add_player(
			state,
			state.lobby_code,
			StringName(PLAYER_ID_FORMAT % index),
			PLAYER_NAME_FORMAT % index
		)
	LobbyRules.start_match(state, HOST_ID)
	return state


# Only the phone that takes over is left connected, so nobody is waiting to rejoin.
func _create_state_with_everyone_else_out() -> LobbyState:
	var state: LobbyState = _create_state_in_match()
	for player: PlayerInfo in state.players:
		if player.id != NEXT_HOST_ID:
			player.change_connection_state(PlayerInfo.ConnectionState.OUT)
	return state


func _is_enet_port_free() -> bool:
	var probe := ENetMultiplayerPeer.new()
	var is_free: bool = probe.create_server(LanTransport.ENET_PORT, 1) == OK
	probe.close()
	return is_free


func _record_match_ended(transport: LanTransport) -> Array:
	var ended: Array = []
	transport.match_ended.connect(func(reason: StringName) -> void: ended.append(reason))
	return ended
