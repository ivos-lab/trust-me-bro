class_name LanTransport
extends NetworkTransport

const DISCOVERY_PORT: int = 42424
const ENET_PORT: int = 42425
const MAX_ENET_PEERS: int = 16
const DISCOVER_PREFIX: String = "TMB_DISCOVER:"
const REPLY_PREFIX: String = "TMB_LOBBY:"
const DISCOVERY_TIMEOUT_SEC: float = 2.5
const PROBE_INTERVAL_SEC: float = 0.5
const CONNECT_TIMEOUT_SEC: float = 5.0
const REJECT_DISCONNECT_SEC: float = 1.0
const HOST_LEFT_REASON: String = "Host left the lobby"

var _peer: ENetMultiplayerPeer = null
var _udp: PacketPeerUDP = null
var _state: LobbyState = null
var _local_id: String = ""
var _pending_code: String = ""
var _pending_name: String = ""
var _is_host: bool = false
var _is_joined: bool = false
var _is_connecting: bool = false
var _elapsed: float = 0.0
var _probe_cooldown: float = 0.0
var _peer_ids: Dictionary = {}
var _reject_timers: Dictionary = {}


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _exit_tree() -> void:
	_cleanup()


func _process(delta: float) -> void:
	if _is_host:
		_poll_host_udp()
		_tick_reject_timers(delta)
	elif _is_connecting and _udp != null:
		_poll_client_udp(delta)
	elif _is_connecting and _peer != null:
		_elapsed += delta
		if _elapsed >= CONNECT_TIMEOUT_SEC:
			_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, "Lobby not found")


func create_lobby(local_player_id: String, display_name: String) -> void:
	var name_check: Dictionary = LobbyRules.validate_display_name(display_name)
	if not bool(name_check.get("ok", false)):
		join_failed.emit(str(name_check.get("code", "")), str(name_check.get("message", "")))
		return

	_cleanup()
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if enet.create_server(ENET_PORT, MAX_ENET_PEERS) != OK:
		join_failed.emit("HOST_START_FAILED", "Could not start lobby host (port %d in use)" % ENET_PORT)
		return

	var code: String = LobbyRules.generate_lobby_code()
	_start_host_udp()
	_peer = enet
	multiplayer.multiplayer_peer = _peer

	_state = LobbyState.new()
	_state.lobby_code = code
	_state.host_id = local_player_id
	_state.players.append(PlayerInfo.new(local_player_id, str(name_check["value"]), true))

	_local_id = local_player_id
	_is_host = true
	_is_joined = true
	_peer_ids = {1: local_player_id}
	lobby_created.emit(_state.duplicate_state())


func join_lobby(local_player_id: String, lobby_code: String, display_name: String, host_ip: String = "") -> void:
	var name_check: Dictionary = LobbyRules.validate_display_name(display_name)
	if not bool(name_check.get("ok", false)):
		join_failed.emit(str(name_check.get("code", "")), str(name_check.get("message", "")))
		return

	var code: String = LobbyRules.normalize_code(lobby_code)
	if code.is_empty():
		join_failed.emit(LobbyRules.ERR_INVALID_CODE, "Lobby not found")
		return

	_cleanup()
	_local_id = local_player_id
	_pending_code = code
	_pending_name = str(name_check["value"])
	_is_connecting = true

	var ip: String = host_ip.strip_edges()
	if ip.is_empty():
		if not _start_client_udp():
			_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, "Lobby not found")
	else:
		_connect_enet(ip, ENET_PORT)


func leave_lobby() -> void:
	var was_active: bool = _is_joined or _is_connecting
	if _is_host and _peer != null:
		for pid: Variant in _peer_ids.keys():
			var peer_id: int = int(pid)
			if peer_id != 1 and multiplayer.get_peers().has(peer_id):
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
	for pid: Variant in _peer_ids.keys():
		var peer_id: int = int(pid)
		if peer_id != 1 and multiplayer.get_peers().has(peer_id):
			_notify_match_started.rpc_id(peer_id, snapshot)
	match_started.emit(_state.duplicate_state())


func get_lobby_state() -> LobbyState:
	return _state.duplicate_state() if _state != null else null


func get_host_addresses() -> PackedStringArray:
	var ips: PackedStringArray = PackedStringArray()
	for addr: String in IP.get_local_addresses():
		if addr.contains(":") or not addr.contains("."):
			continue
		if addr.begins_with("127.") or addr.begins_with("169.254."):
			continue
		ips.append(addr)
	return ips


func is_host() -> bool:
	return _is_host


# shortcut: UDP broadcast discovery; swap or extend with mDNS/Bonjour when adding iOS LAN support.
func _start_host_udp() -> void:
	var socket: PacketPeerUDP = PacketPeerUDP.new()
	if socket.bind(DISCOVERY_PORT, "0.0.0.0") == OK:
		_udp = socket
	else:
		socket.close()
		push_warning("LanTransport: UDP port %d unavailable; manual Host IP still works." % DISCOVERY_PORT)


func _start_client_udp() -> bool:
	var socket: PacketPeerUDP = PacketPeerUDP.new()
	socket.set_broadcast_enabled(true)
	if socket.bind(0, "0.0.0.0") != OK:
		socket.close()
		return false
	_udp = socket
	_elapsed = 0.0
	_probe_cooldown = 0.0
	_send_udp_probes()
	return true


func _stop_udp() -> void:
	if _udp != null:
		_udp.close()
		_udp = null


func _send_udp_probes() -> void:
	if _udp == null or _pending_code.is_empty():
		return
	var payload: PackedByteArray = (DISCOVER_PREFIX + _pending_code).to_utf8_buffer()
	for target: String in ["255.255.255.255", "127.0.0.1"]:
		if _udp.set_dest_address(target, DISCOVERY_PORT) == OK:
			_udp.put_packet(payload)


func _poll_host_udp() -> void:
	if _udp == null or _state == null:
		return
	while _udp.get_available_packet_count() > 0:
		var packet: PackedByteArray = _udp.get_packet()
		if _udp.get_packet_error() != OK:
			continue
		var msg: String = packet.get_string_from_utf8().strip_edges()
		if not msg.begins_with(DISCOVER_PREFIX):
			continue
		if LobbyRules.normalize_code(msg.substr(DISCOVER_PREFIX.length())) != _state.lobby_code:
			continue
		var reply: String = "%s%s:%d" % [REPLY_PREFIX, _state.lobby_code, ENET_PORT]
		if _udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port()) == OK:
			_udp.put_packet(reply.to_utf8_buffer())


func _poll_client_udp(delta: float) -> void:
	while _udp != null and _udp.get_available_packet_count() > 0:
		var packet: PackedByteArray = _udp.get_packet()
		if _udp.get_packet_error() != OK:
			continue
		var sender_ip: String = _udp.get_packet_ip()
		var parts: PackedStringArray = packet.get_string_from_utf8().strip_edges().split(":")
		if parts.size() == 3 and parts[0] == "TMB_LOBBY" and LobbyRules.normalize_code(parts[1]) == _pending_code and parts[2].is_valid_int():
			var port: int = int(parts[2])
			_stop_udp()
			_connect_enet(sender_ip, port)
			return
	_elapsed += delta
	_probe_cooldown += delta
	if _elapsed >= DISCOVERY_TIMEOUT_SEC:
		_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, "Lobby not found")
	elif _probe_cooldown >= PROBE_INTERVAL_SEC:
		_probe_cooldown = 0.0
		_send_udp_probes()


func _connect_enet(host_ip: String, port: int) -> void:
	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if enet.create_client(host_ip, port) != OK:
		_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, "Lobby not found")
		return
	_peer = enet
	multiplayer.multiplayer_peer = _peer
	_elapsed = 0.0


func _cleanup() -> void:
	_stop_udp()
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
	_elapsed = 0.0
	_probe_cooldown = 0.0
	_peer_ids.clear()
	_reject_timers.clear()


func _fail_join(code: String, message: String) -> void:
	_cleanup()
	join_failed.emit(code, message)


func _broadcast_state(exclude_peer: int = -1) -> void:
	var snapshot: Dictionary = _state.to_dict()
	for pid: Variant in _peer_ids.keys():
		var peer_id: int = int(pid)
		if peer_id != 1 and peer_id != exclude_peer and multiplayer.get_peers().has(peer_id):
			_sync_lobby_state.rpc_id(peer_id, snapshot)


func _reject_peer(peer_id: int, code: String, message: String) -> void:
	_reject_join.rpc_id(peer_id, code, message)
	_reject_timers[peer_id] = REJECT_DISCONNECT_SEC


func _tick_reject_timers(delta: float) -> void:
	for pid: Variant in _reject_timers.keys():
		var peer_id: int = int(pid)
		var remaining: float = float(_reject_timers[peer_id]) - delta
		if remaining <= 0.0:
			_reject_timers.erase(peer_id)
			if _peer != null and multiplayer.get_peers().has(peer_id):
				_peer.disconnect_peer(peer_id, false)
		else:
			_reject_timers[peer_id] = remaining


func _on_connected_to_server() -> void:
	if _peer != null and multiplayer.multiplayer_peer == _peer and _is_connecting and not _is_host:
		_request_join.rpc_id(1, _pending_code, _local_id, _pending_name)


func _on_connection_failed() -> void:
	if _peer != null and multiplayer.multiplayer_peer == _peer and not _is_host:
		_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, "Lobby not found")


func _on_server_disconnected() -> void:
	if _peer == null or multiplayer.multiplayer_peer != _peer or _is_host:
		return
	var was_joined: bool = _is_joined
	_cleanup()
	if was_joined:
		lobby_closed.emit(HOST_LEFT_REASON)
	else:
		join_failed.emit(LobbyRules.ERR_LOBBY_NOT_FOUND, "Lobby not found")


func _on_peer_disconnected(peer_id: int) -> void:
	_reject_timers.erase(peer_id)
	if _peer == null or multiplayer.multiplayer_peer != _peer or not _is_host or not _peer_ids.has(peer_id):
		return
	var removed_id: String = str(_peer_ids[peer_id])
	_peer_ids.erase(peer_id)
	var remaining: Array[PlayerInfo] = []
	for player: PlayerInfo in _state.players:
		if player.id != removed_id:
			remaining.append(player)
	_state.players = remaining
	_broadcast_state()
	lobby_updated.emit(_state.duplicate_state())


@rpc("any_peer", "reliable")
func _request_join(submitted_code: String, player_id: String, display_name: String) -> void:
	if not _is_host or _state == null or not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or _peer_ids.has(sender):
		return

	var name_check: Dictionary = LobbyRules.validate_display_name(display_name)
	if not bool(name_check.get("ok", false)):
		_reject_peer(sender, str(name_check["code"]), str(name_check["message"]))
		return
	var join_check: Dictionary = LobbyRules.validate_join(_state, submitted_code)
	if not bool(join_check.get("ok", false)):
		_reject_peer(sender, str(join_check["code"]), str(join_check["message"]))
		return
	var clean_id: String = player_id.strip_edges()
	if clean_id.is_empty() or _state.has_player(clean_id):
		_reject_peer(sender, "DUPLICATE_PLAYER", "Player already in lobby")
		return

	_state.players.append(PlayerInfo.new(clean_id, str(name_check["value"]), false))
	_peer_ids[sender] = clean_id
	_accept_join.rpc_id(sender, _state.to_dict())
	_broadcast_state(sender)
	lobby_updated.emit(_state.duplicate_state())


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
