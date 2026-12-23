extends GdUnitTestSuite

## Tests that only the next host's phone holds the backup, over localhost.
## Each phone has its own scene branch and its own connection, as real games would.

const FIRST_PORT := 42740
const PORT_TRIES := 20
const TIMEOUT_MS := 2000
# Long enough for a wrong message to arrive over localhost.
const SETTLE_MS := 250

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
	var backup: Dictionary:
		get:
			return sync._backup
