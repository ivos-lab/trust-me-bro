extends Node

signal lobby_created(state: LobbyState)
signal lobby_joined(state: LobbyState)
signal lobby_updated(state: LobbyState)
signal join_failed(message: String)
signal match_started(state: LobbyState, local_role: RoleRules.Role)
signal lobby_closed(reason: String)
signal match_ended(reason: StringName)
signal match_time_changed(seconds: int, paused: bool)
signal character_moved(player_id: String, position: Vector2)

# Fixed child name guarantees identical /root/NetworkManager/Transport RPC paths across peers.
const TRANSPORT_NODE_NAME: StringName = &"Transport"
# Fixed child name guarantees identical /root/NetworkManager/MatchSync RPC paths across peers.
const MATCH_SYNC_NODE_NAME: StringName = &"MatchSync"

var local_player_id: StringName = &""
# Fallback for standalone debug scenes; Main overwrites this from ProfileStore.
var local_display_name: String = ""
var _transport: NetworkTransport = null
var _match_sync: MatchSync = null


func _ready() -> void:
	var crypto: Crypto = Crypto.new()
	local_player_id = StringName("player_" + crypto.generate_random_bytes(8).hex_encode())
	var suffix: int = int(local_player_id.substr(7, 4).hex_to_int()) % 900 + 100
	local_display_name = "Player %d" % suffix
	_match_sync = MatchSync.new()
	_match_sync.name = MATCH_SYNC_NODE_NAME
	add_child(_match_sync)
	_match_sync.time_changed.connect(match_time_changed.emit)
	set_transport(LanTransport.new())


func set_transport(transport: NetworkTransport) -> void:
	if _transport != null:
		_transport.leave_lobby()
		remove_child(_transport)
		_transport.queue_free()
		_transport = null

	_transport = transport
	if _transport == null:
		_match_sync.setup(null)
		_match_sync.clear()
		return

	_transport.name = TRANSPORT_NODE_NAME
	add_child(_transport)
	_match_sync.setup(_transport)
	# Connected before the re-emits below, so the timer exists when Main handles match_started.
	_transport.match_started.connect(_on_transport_match_started)
	_transport.lobby_closed.connect(_on_transport_lobby_closed)
	_transport.match_ended.connect(_on_transport_match_ended)
	_transport.became_host.connect(_match_sync.take_over_clock)
	_transport.lobby_created.connect(lobby_created.emit)
	_transport.lobby_joined.connect(lobby_joined.emit)
	_transport.lobby_updated.connect(lobby_updated.emit)
	_transport.join_failed.connect(join_failed.emit)
	_transport.match_started.connect(match_started.emit)
	_transport.lobby_closed.connect(lobby_closed.emit)
	_transport.match_ended.connect(match_ended.emit)
	_transport.character_moved.connect(character_moved.emit)


func create_lobby() -> void:
	if not _ensure_transport():
		return
	_transport.create_lobby(local_player_id, local_display_name)


func join_lobby(lobby_code: String) -> void:
	if not _ensure_transport():
		return
	_transport.join_lobby(local_player_id, lobby_code, local_display_name)


func select_color(color_id: StringName) -> void:
	if _transport != null:
		_transport.select_color(color_id)


func send_character_position(position: Vector2) -> void:
	if _transport != null:
		_transport.send_character_position(position)


func leave_lobby() -> void:
	if _transport != null:
		_transport.leave_lobby()


# TEMP: debug-only way to simulate a dropped connection;
# remove once drops are tested on real phones.
func debug_drop_connection() -> void:
	if _transport != null:
		_transport.debug_drop_connection()


func start_match() -> void:
	if _transport != null:
		_transport.start_match()


func get_player_id(peer_id: int) -> StringName:
	return _transport.get_player_id(peer_id) if _transport != null else &""


func is_host() -> bool:
	return _transport.is_host() if _transport != null else false


func get_admitted_peer_ids() -> Array[int]:
	if _transport == null:
		return []
	return _transport.get_admitted_peer_ids()


func get_host_situation() -> SituationResource:
	return _transport.get_host_situation() if _transport != null else null


func get_match_seconds_left() -> int:
	return _match_sync.get_seconds_left()


func is_match_paused() -> bool:
	return _match_sync.is_timer_paused()


# TEMP: debug meeting toggle; replace with IV-111 [S-41] Call a meeting.
func toggle_debug_meeting() -> void:
	_match_sync.toggle_debug_meeting()


func _ensure_transport() -> bool:
	if _transport != null:
		return true
	join_failed.emit("No network transport available")
	return false


func _on_transport_match_started(_state: LobbyState, _local_role: RoleRules.Role) -> void:
	_match_sync.start_match()


func _on_transport_lobby_closed(_reason: String) -> void:
	_match_sync.clear()


# The clock is over with the match, so a late time update has nothing left to change.
func _on_transport_match_ended(_reason: StringName) -> void:
	_match_sync.clear()
