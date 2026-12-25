extends GdUnitTestSuite

## Tests that only the next host's phone holds the backup, over localhost.
## Each phone has its own scene branch and its own connection, as real games would.

const FIRST_PORT := 42740
const PORT_TRIES := 20
const TIMEOUT_MS := 2000
# Long enough for a wrong message to arrive over localhost.
const SETTLE_MS := 250
const HOST_ID := &"player_host"
const GUEST_A_ID := &"player_a"
const GUEST_B_ID := &"player_b"
const FIXED_SEED := 1234

var _host: Phone
var _guest_a: Phone
var _guest_b: Phone
var _next_host_peer_id := 0
var _host_data: Dictionary = {}


func before_test() -> void:
	_next_host_peer_id = 0
	_host_data = {"votes": 1}
	_host = _create_phone("HostPhone")
	_guest_a = _create_phone("GuestPhoneA")
	_guest_b = _create_phone("GuestPhoneB")
	var port := _start_server()
	assert_int(port).is_greater(0)
	for guest: Phone in [_guest_a, _guest_b]:
		var peer := ENetMultiplayerPeer.new()
		peer.create_client("127.0.0.1", port)
		guest.api.multiplayer_peer = peer
	await _wait_until(func() -> bool: return _host.api.get_peers().size() == 2)
	assert_int(_host.api.get_peers().size()).is_equal(2)


func after_test() -> void:
	for phone: Phone in [_guest_a, _guest_b, _host]:
		var path := phone.root.get_path()
		# A host that handed over already closed its own connection.
		if phone.api.has_multiplayer_peer():
			phone.api.multiplayer_peer.close()
		phone.root.free()
		get_tree().set_multiplayer(null, path)


func test_start_sending_reaches_only_the_next_host() -> void:
	_next_host_peer_id = _guest_a.api.get_unique_id()
	_start_sending()

	await _wait_until(func() -> bool: return not _guest_a.backup.is_empty())
	await _settle()

	assert_dict(_guest_a.backup).is_equal({"votes": 1})
	assert_dict(_guest_b.backup).is_empty()


func test_changed_data_replaces_the_copy() -> void:
	_next_host_peer_id = _guest_a.api.get_unique_id()
	_start_sending()
	await _wait_until(func() -> bool: return not _guest_a.backup.is_empty())

	_host_data["votes"] = 2
	await _wait_until(func() -> bool: return _guest_a.backup.get("votes") == 2)

	assert_dict(_guest_a.backup).is_equal({"votes": 2})


func test_new_next_host_gets_the_copy_and_the_old_one_loses_it() -> void:
	_next_host_peer_id = _guest_a.api.get_unique_id()
	_start_sending()
	await _wait_until(func() -> bool: return not _guest_a.backup.is_empty())

	_next_host_peer_id = _guest_b.api.get_unique_id()
	await _wait_until(func() -> bool: return not _guest_b.backup.is_empty())
	await _wait_until(func() -> bool: return _guest_a.backup.is_empty())

	assert_dict(_guest_b.backup).is_equal({"votes": 1})
	assert_dict(_guest_a.backup).is_empty()


func test_no_next_host_sends_nothing() -> void:
	_start_sending()
	await _settle()

	assert_dict(_guest_a.backup).is_empty()
	assert_dict(_guest_b.backup).is_empty()


func test_take_backup_returns_the_copy_once() -> void:
	_next_host_peer_id = _guest_a.api.get_unique_id()
	_start_sending()
	await _wait_until(func() -> bool: return not _guest_a.backup.is_empty())

	assert_dict(_guest_a.sync.take_backup()).is_equal({"votes": 1})
	assert_dict(_guest_a.sync.take_backup()).is_empty()


func test_stop_ends_sending() -> void:
	_next_host_peer_id = _guest_a.api.get_unique_id()
	_start_sending()
	await _wait_until(func() -> bool: return not _guest_a.backup.is_empty())

	_host.sync.stop()
	_host_data["votes"] = 2
	await _settle()

	assert_dict(_guest_a.backup).is_equal({"votes": 1})


func test_change_right_before_a_planned_handover_arrives_before_the_announcement() -> void:
	var host_transport := _add_transports()
	host_transport._sync_role_backup()
	_next_host_peer_id = _guest_a.api.get_unique_id()
	_start_sending()
	await _wait_until(func() -> bool: return not _guest_a.backup.is_empty())
	# Only the handover itself may send the last change.
	_host.sync.set_process(false)
	_host_data["votes"] = 2

	host_transport.leave_lobby()
	await _wait_until(func() -> bool: return _guest_a.transport.is_handover_announced)

	assert_bool(_guest_a.transport.is_handover_announced).is_true()
	assert_dict(_guest_a.transport.backup_at_handover).is_equal({"votes": 2})
	assert_dict(_guest_b.backup).is_empty()


func test_next_host_picked_by_the_handover_itself_gets_the_backup() -> void:
	var host_transport := _add_transports()
	_host.sync.start_sending(
		func() -> Dictionary: return _host_data.duplicate(true),
		host_transport.get_next_host_peer_id
	)
	await _settle()
	assert_dict(_guest_a.backup).is_empty()
	_host.sync.set_process(false)

	host_transport.leave_lobby()
	await _wait_until(func() -> bool: return _guest_a.transport.is_handover_announced)

	assert_bool(_guest_a.transport.is_handover_announced).is_true()
	assert_dict(_guest_a.transport.backup_at_handover).is_equal({"votes": 1})


func test_flush_now_without_a_connection_sends_nothing() -> void:
	_next_host_peer_id = _guest_a.api.get_unique_id()
	_start_sending()
	_host.api.multiplayer_peer.close()
	_host.api.multiplayer_peer = null

	_host.sync.flush_now()

	assert_dict(_host.sync._sent_backup).is_empty()


## Gives each phone a transport in the middle of a match, with guest A next in line as host.
func _add_transports() -> LanTransport:
	var rng := RandomNumberGenerator.new()
	rng.seed = FIXED_SEED
	var state := LobbyRules.create_lobby(HOST_ID, "Host", rng)
	LobbyRules.add_player(state, state.lobby_code, GUEST_A_ID, "Guest A")
	LobbyRules.add_player(state, state.lobby_code, GUEST_B_ID, "Guest B")
	for index: int in range(state.players.size(), LobbyState.DEFAULT_MIN_PLAYERS):
		LobbyRules.add_player(state, state.lobby_code, StringName("player_%d" % index), "Guest")
	LobbyRules.start_match(state, HOST_ID)

	# The host is a Citizen, because a Peddler who leaves ends the match instead.
	for guest: Phone in [_guest_a, _guest_b]:
		guest.transport = GuestTransport.new()
		guest.transport.sync = guest.sync
		guest.transport.name = "Transport"
		guest.root.add_child(guest.transport)

	var transport := LanTransport.new()
	transport.name = "Transport"
	_host.root.add_child(transport)
	transport._peer = _host.api.multiplayer_peer
	transport._is_host = true
	transport._is_joined = true
	transport._local_id = HOST_ID
	transport._state = state
	transport._match_roles = {
		HOST_ID: RoleRules.Role.CITIZEN,
		GUEST_A_ID: RoleRules.Role.CITIZEN,
		GUEST_B_ID: RoleRules.Role.PEDDLER,
	}
	transport._peer_to_player = {
		1: HOST_ID,
		_guest_a.api.get_unique_id(): GUEST_A_ID,
		_guest_b.api.get_unique_id(): GUEST_B_ID,
	}
	transport.handover_starting.connect(_host.sync.flush_now)
	return transport


func _start_sending() -> void:
	_host.sync.start_sending(
		func() -> Dictionary: return _host_data.duplicate(true),
		func() -> int: return _next_host_peer_id
	)


func _create_phone(phone_name: String) -> Phone:
	var phone := Phone.new()
	phone.root = Node.new()
	phone.root.name = phone_name
	add_child(phone.root)
	phone.api = SceneMultiplayer.new()
	get_tree().set_multiplayer(phone.api, phone.root.get_path())
	phone.sync = HostBackupSync.new()
	phone.sync.name = "HostBackupSync"
	phone.root.add_child(phone.sync)
	return phone


func _start_server() -> int:
	for offset: int in range(PORT_TRIES):
		var peer := ENetMultiplayerPeer.new()
		if peer.create_server(FIRST_PORT + offset) == OK:
			_host.api.multiplayer_peer = peer
			return FIRST_PORT + offset
	return 0


func _wait_until(condition: Callable) -> void:
	var deadline := Time.get_ticks_msec() + TIMEOUT_MS
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


func _settle() -> void:
	await await_millis(SETTLE_MS)


class Phone:
	var root: Node
	var api: SceneMultiplayer
	var sync: HostBackupSync
	var transport: GuestTransport
	var backup: Dictionary:
		get:
			return sync._backup


## Remembers what this phone held when the handover was announced, and doesn't take over.
class GuestTransport:
	extends LanTransport

	var sync: HostBackupSync
	var is_handover_announced := false
	var backup_at_handover: Dictionary = {}

	@rpc("authority", "call_remote", "reliable")
	func notify_handover(_next_host_id: StringName) -> void:
		is_handover_announced = true
		backup_at_handover = sync._backup
