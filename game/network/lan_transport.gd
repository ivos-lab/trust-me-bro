class_name LanTransport
extends NetworkTransport

# LAN P2P transport over ENet (host phone acts as Peer 1 authority).
# Mounted at /root/NetworkManager/Transport so @rpc node paths match across peers.
# Delegates Wi-Fi UDP discovery to LanDiscovery; this file owns only ENet + lobby RPCs.

const ENET_PORT: int = 42425
# Headroom above 6 lets extra/late joiners connect long enough to receive a specific rejection reason.
const MAX_ENET_PEERS: int = 16
const CONNECT_TIMEOUT_SEC: float = 5.0
# Gives reliable rejection RPCs time to flush before the host disconnects an unadmitted peer.
const REJECT_DISCONNECT_SEC: float = 1.0
const HOST_LEFT_REASON: String = "Host left the lobby"
const ERR_HOST_START_FAILED: String = "HOST_START_FAILED"

var _discovery: LanDiscovery = LanDiscovery.new()
var _peer: ENetMultiplayerPeer = null
var _state: LobbyState = null
var _local_id: String = ""
var _pending_code: String = ""
var _pending_name: String = ""
var _is_host: bool = false
var _is_joined: bool = false
var _is_connecting: bool = false
var _connect_elapsed: float = 0.0
# Maps admitted ENet peer IDs -> player IDs so broadcasts never reach unadmitted peers.
var _peer_ids: Dictionary = {}
var _reject_timers: Dictionary = {}


func _ready() -> void:
	_discovery.host_found.connect(_on_discovery_host_found)
	_discovery.timed_out.connect(_on_discovery_timed_out)

	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _exit_tree() -> void:
	_cleanup()


func _process(delta: float) -> void:
	_discovery.poll(delta)
	if _is_host:
		_tick_reject_timers(delta)
	elif _is_connecting and _peer != null:
		_connect_elapsed += delta
		if _connect_elapsed >= CONNECT_TIMEOUT_SEC:
			_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)


# --- Transport API ---

func create_lobby(local_player_id: String, display_name: String) -> void:
	var name_check: LobbyRules.ValidationResult = LobbyRules.validate_display_name(display_name)
	if not name_check.ok:
		join_failed.emit(name_check.code, name_check.message)
		return

	_cleanup()
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if enet.create_server(ENET_PORT, MAX_ENET_PEERS) != OK:
		join_failed.emit(
			ERR_HOST_START_FAILED,
			"Could not start lobby host (port %d in use)" % ENET_PORT
		)
		return

	_peer = enet
	multiplayer.multiplayer_peer = _peer

	_state = LobbyState.new()
	_state.lobby_code = LobbyRules.generate_lobby_code()
	_state.host_id = local_player_id
	_state.players.append(PlayerInfo.new(local_player_id, name_check.value, true))

	_local_id = local_player_id
	_is_host = true
	_is_joined = true
	_peer_ids = {1: local_player_id}
	_discovery.start_host(_state.lobby_code, ENET_PORT)
	lobby_created.emit(_state.duplicate_state())


func join_lobby(local_player_id: String, lobby_code: String, display_name: String, host_ip: String = "") -> void:
	var name_check: LobbyRules.ValidationResult = LobbyRules.validate_display_name(display_name)
	if not name_check.ok:
		join_failed.emit(name_check.code, name_check.message)
		return

	var code: String = LobbyRules.normalize_code(lobby_code)
	if code.is_empty():
		join_failed.emit(LobbyRules.ERR_INVALID_CODE, LobbyRules.MSG_LOBBY_NOT_FOUND)
		return

	_cleanup()
	_local_id = local_player_id
	_pending_code = code
	_pending_name = name_check.value
	_is_connecting = true

	var ip: String = host_ip.strip_edges()
	if ip.is_empty():
		if not _discovery.start_client(code):
			_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)
	else:
		_connect_enet(ip, ENET_PORT)


func leave_lobby() -> void:
	var was_active: bool = _is_joined or _is_connecting
	if _is_host and _peer != null:
		for peer_id: int in _get_connected_client_peers():
			_notify_lobby_closed.rpc_id(peer_id, HOST_LEFT_REASON)
		if _peer.host != null:
			_peer.host.flush()

	_cleanup()
	if was_active:
		lobby_closed.emit("")


func start_match() -> void:
	if not _is_host or not LobbyRules.can_start_match(_state, _local_id):
		return

	_state.status = LobbyState.Status.IN_MATCH
	var snapshot: Dictionary = _state.to_dict()
	for peer_id: int in _get_connected_client_peers():
		_notify_match_started.rpc_id(peer_id, snapshot)
	match_started.emit(_state.duplicate_state())


func get_host_addresses() -> PackedStringArray:
	var ips: PackedStringArray = PackedStringArray()
	for addr: String in IP.get_local_addresses():
		if addr.contains(":") or not addr.contains("."):
			continue
		if addr.begins_with("127.") or addr.begins_with("169.254."):
			continue
		ips.append(addr)

	if ips.is_empty():
		ips.append("127.0.0.1")
	return ips


# --- Host (Peer 1) ---

func _on_peer_disconnected(peer_id: int) -> void:
	_reject_timers.erase(peer_id)
	if _peer == null or multiplayer.multiplayer_peer != _peer or not _is_host or not _peer_ids.has(peer_id):
		return

	var removed_id: String = str(_peer_ids[peer_id])
	_peer_ids.erase(peer_id)
	_state.remove_player(removed_id)
	_broadcast_state()
	lobby_updated.emit(_state.duplicate_state())


func _get_connected_client_peers(exclude_peer: int = -1) -> Array[int]:
	var connected: PackedInt32Array = multiplayer.get_peers()
	var result: Array[int] = []
	for pid: Variant in _peer_ids.keys():
		var peer_id: int = int(pid)
		if peer_id != 1 and peer_id != exclude_peer and connected.has(peer_id):
			result.append(peer_id)
	return result


func _broadcast_state(exclude_peer: int = -1) -> void:
	var snapshot: Dictionary = _state.to_dict()
	for peer_id: int in _get_connected_client_peers(exclude_peer):
		_sync_lobby_state.rpc_id(peer_id, snapshot)


func _reject_peer(peer_id: int, code: String, message: String) -> void:
	_reject_join.rpc_id(peer_id, code, message)
	_reject_timers[peer_id] = REJECT_DISCONNECT_SEC


func _tick_reject_timers(delta: float) -> void:
	if _reject_timers.is_empty():
		return
	var connected: PackedInt32Array = multiplayer.get_peers()
	for pid: Variant in _reject_timers.keys():
		var peer_id: int = int(pid)
		var remaining: float = float(_reject_timers[peer_id]) - delta
		if remaining <= 0.0:
			_reject_timers.erase(peer_id)
			if _peer != null and connected.has(peer_id):
				_peer.disconnect_peer(peer_id, false)
		else:
			_reject_timers[peer_id] = remaining


@rpc("any_peer", "reliable")
func _request_join(submitted_code: String, player_id: String, display_name: String) -> void:
	if not _is_host or _state == null or not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or _peer_ids.has(sender):
		return

	var name_check: LobbyRules.ValidationResult = LobbyRules.validate_display_name(display_name)
	if not name_check.ok:
		_reject_peer(sender, name_check.code, name_check.message)
		return

	var join_check: LobbyRules.ValidationResult = LobbyRules.validate_join(_state, submitted_code, player_id)
	if not join_check.ok:
		_reject_peer(sender, join_check.code, join_check.message)
		return

	var clean_id: String = join_check.value
	_state.players.append(PlayerInfo.new(clean_id, name_check.value, false))
	_peer_ids[sender] = clean_id
	_accept_join.rpc_id(sender, _state.to_dict())
	_broadcast_state(sender)
	lobby_updated.emit(_state.duplicate_state())


# --- Client ---

func _on_discovery_host_found(host_ip: String, port: int) -> void:
	if _is_connecting and not _is_host:
		_connect_enet(host_ip, port)


func _on_discovery_timed_out() -> void:
	if _is_connecting and not _is_host:
		_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)


func _connect_enet(host_ip: String, port: int) -> void:
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if enet.create_client(host_ip, port) != OK:
		_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)
		return

	_peer = enet
	multiplayer.multiplayer_peer = _peer
	_connect_elapsed = 0.0


func _on_connected_to_server() -> void:
	if _peer != null and multiplayer.multiplayer_peer == _peer and _is_connecting and not _is_host:
		_request_join.rpc_id(1, _pending_code, _local_id, _pending_name)


func _on_connection_failed() -> void:
	if _peer != null and multiplayer.multiplayer_peer == _peer and not _is_host:
		_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)


func _on_server_disconnected() -> void:
	if _peer == null or multiplayer.multiplayer_peer != _peer or _is_host:
		return
	var was_joined: bool = _is_joined
	_cleanup()
	if was_joined:
		lobby_closed.emit(HOST_LEFT_REASON)
	else:
		join_failed.emit(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)


@rpc("authority", "reliable")
func _accept_join(state_dict: Dictionary) -> void:
	if _is_host or not _is_connecting:
		return
	_is_connecting = false
	_is_joined = true
	_state = LobbyState.from_dict(state_dict)
	lobby_joined.emit(_state.duplicate_state())


@rpc("authority", "reliable")
func _reject_join(code: String, message: String) -> void:
	if not _is_host:
		_fail_join(code, message)


@rpc("authority", "reliable")
func _sync_lobby_state(state_dict: Dictionary) -> void:
	if not _is_host and _is_joined:
		_state = LobbyState.from_dict(state_dict)
		lobby_updated.emit(_state.duplicate_state())


@rpc("authority", "reliable")
func _notify_match_started(state_dict: Dictionary) -> void:
	if not _is_host and _is_joined:
		_state = LobbyState.from_dict(state_dict)
		match_started.emit(_state.duplicate_state())


@rpc("authority", "reliable")
func _notify_lobby_closed(reason: String) -> void:
	if not _is_host and _is_joined:
		_cleanup()
		lobby_closed.emit(reason)


# --- Shared ---

func _cleanup() -> void:
	_discovery.stop()
	var old_peer: ENetMultiplayerPeer = _peer
	_peer = null
	if old_peer != null:
		if multiplayer.multiplayer_peer == old_peer:
			multiplayer.multiplayer_peer = null
		old_peer.close()

	_state = null
	_pending_code = ""
	_pending_name = ""
	_is_host = false
	_is_joined = false
	_is_connecting = false
	_connect_elapsed = 0.0
	_peer_ids.clear()
	_reject_timers.clear()


func _fail_join(code: String, message: String) -> void:
	_cleanup()
	join_failed.emit(code, message)
