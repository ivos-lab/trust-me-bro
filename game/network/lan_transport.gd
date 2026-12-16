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
const ERR_HOST_START_FAILED: StringName = &"HOST_START_FAILED"

# using this topic until host can choose a topic
const DEFAULT_TOPIC: StringName = &"virus"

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
var _host_notice: String = ""
# Maps admitted ENet peer IDs -> player IDs so broadcasts never reach unadmitted peers.
var _peer_to_player: Dictionary[int, String] = {}
var _reject_timers: Dictionary[int, float] = {}
# Host-only secret role map; never serialized into LobbyState or broadcast to peers.
var _match_roles: Dictionary[String, RoleRules.Role] = {}
# Host-only: holds the factuality so it won't be sent to other players
var _situation: SituationResource = null


func _ready() -> void:
	_discovery.host_found.connect(_on_discovery_host_found)
	_discovery.timed_out.connect(_on_discovery_timed_out)

	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_host)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_host_disconnected)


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

	_state = LobbyRules.create_lobby(local_player_id, name_check.value)

	_local_id = local_player_id
	_is_host = true
	_is_joined = true
	_peer_to_player = {1: local_player_id}
	if not _discovery.start_host(_state.lobby_code, ENET_PORT):
		_host_notice = "Auto-discovery unavailable. Share Host LAN IP"
	lobby_created.emit(_state.duplicate_state())


func join_lobby(local_player_id: String, lobby_code: String, display_name: String, host_ip: String = "") -> void:
	var name_check: LobbyRules.ValidationResult = LobbyRules.validate_display_name(display_name)
	if not name_check.ok:
		join_failed.emit(name_check.code, name_check.message)
		return

	var code_check: LobbyRules.ValidationResult = LobbyRules.validate_lobby_code(lobby_code)
	if not code_check.ok:
		join_failed.emit(code_check.code, code_check.message)
		return

	_cleanup()
	_local_id = local_player_id
	_pending_code = code_check.value
	_pending_name = name_check.value
	_is_connecting = true

	var ip: String = host_ip.strip_edges()
	if ip.is_empty():
		if not _discovery.start_client(code_check.value):
			_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)
	else:
		_connect_enet(ip, ENET_PORT)


func select_color(color_id: StringName) -> void:
	if _is_host:
		_apply_color_change(_local_id, color_id)
	elif _is_joined and _peer != null:
		request_color_change.rpc_id(1, String(color_id))


func send_character_position(position: Vector2) -> void:
	if _is_host:
		_apply_character_movement(_local_id, position)
	elif _is_joined and _peer != null:
		request_character_move.rpc_id(1, position)


func leave_lobby() -> void:
	var was_active: bool = _is_joined or _is_connecting
	if _is_host and _peer != null:
		for peer_id: int in _get_connected_client_peers():
			notify_lobby_closed.rpc_id(peer_id, HOST_LEFT_REASON)
		if _peer.host != null:
			_peer.host.flush()

	_cleanup()
	if was_active:
		lobby_closed.emit("")


func start_match() -> void:
	if not _is_host or not LobbyRules.can_start_match(_state, _local_id):
		return

	var player_ids: Array[String] = []
	for player: PlayerInfo in _state.players:
		player_ids.append(player.id)

	var roles: Dictionary[String, RoleRules.Role] = RoleRules.assign_roles(player_ids)
	if roles.size() != _state.players.size() or not roles.has(_local_id):
		return

	var situation: SituationResource = SituationLoader.load_situation(DEFAULT_TOPIC)
	if situation == null:
		return

	if not LobbyRules.start_match(_state, _local_id):
		return

	_match_roles = roles
	_situation = situation
	var snapshot: Dictionary = _state.to_dict()
	for peer_id: int in _get_connected_client_peers():
		var peer_player_id: String = _peer_to_player[peer_id]
		var peer_role: RoleRules.Role = _match_roles.get(peer_player_id, RoleRules.Role.NONE)
		if RoleRules.is_valid_assigned_role(peer_role):
			notify_match_started.rpc_id(peer_id, snapshot, int(peer_role))
	match_started.emit(_state.duplicate_state(), _match_roles[_local_id])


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


func get_host_notice() -> String:
	return _host_notice


## Returns the player id of an admitted peer, or "" for a peer the host never admitted.
## Only the host fills _peer_to_player, so on a client phone this always returns "".
func get_player_id(p_peer_id: int) -> String:
	return _peer_to_player.get(p_peer_id, "")


# --- Host (Peer 1) ---

func _on_peer_disconnected(peer_id: int) -> void:
	_reject_timers.erase(peer_id)
	if _peer == null or multiplayer.multiplayer_peer != _peer or not _is_host or not _peer_to_player.has(peer_id):
		return

	var removed_id: String = _peer_to_player[peer_id]
	_peer_to_player.erase(peer_id)
	_state.remove_player(removed_id)
	_broadcast_state()
	lobby_updated.emit(_state.duplicate_state())


func _get_connected_client_peers(exclude_peer: int = -1) -> Array[int]:
	var connected: PackedInt32Array = multiplayer.get_peers()
	var result: Array[int] = []
	for peer_id: int in _peer_to_player.keys():
		if peer_id != 1 and peer_id != exclude_peer and connected.has(peer_id):
			result.append(peer_id)
	return result


func _broadcast_state(exclude_peer: int = -1) -> void:
	var snapshot: Dictionary = _state.to_dict()
	for peer_id: int in _get_connected_client_peers(exclude_peer):
		sync_lobby_state.rpc_id(peer_id, snapshot)


func _reject_peer(peer_id: int, code: StringName, message: String) -> void:
	reject_join.rpc_id(peer_id, code, message)
	_reject_timers[peer_id] = REJECT_DISCONNECT_SEC


func _tick_reject_timers(delta: float) -> void:
	if _reject_timers.is_empty():
		return
	var connected: PackedInt32Array = multiplayer.get_peers()
	for peer_id: int in _reject_timers.keys():
		var remaining: float = _reject_timers[peer_id] - delta
		if remaining <= 0.0:
			_reject_timers.erase(peer_id)
			if _peer != null and connected.has(peer_id):
				_peer.disconnect_peer(peer_id, false)
		else:
			_reject_timers[peer_id] = remaining


@rpc("any_peer", "call_remote", "reliable")
func request_join(submitted_code: String, player_id: String, display_name: String) -> void:
	if not _is_host or _state == null or not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or _peer_to_player.has(sender) or _reject_timers.has(sender):
		return

	var add_check: LobbyRules.ValidationResult = LobbyRules.add_player(_state, submitted_code, player_id, display_name)
	if not add_check.ok:
		_reject_peer(sender, add_check.code, add_check.message)
		return

	_peer_to_player[sender] = add_check.value
	accept_join.rpc_id(sender, _state.to_dict())
	_broadcast_state(sender)
	lobby_updated.emit(_state.duplicate_state())


@rpc("any_peer", "call_remote", "reliable")
func request_color_change(color_id_str: String) -> void:
	if not _is_host or _state == null or not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or not _peer_to_player.has(sender):
		return
	_apply_color_change(_peer_to_player[sender], StringName(color_id_str))


@rpc("any_peer", "call_remote", "unreliable_ordered")
func request_character_move(position: Vector2) -> void:
	if not _is_host or _state == null or not multiplayer.is_server():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or not _peer_to_player.has(sender):
		return
	if _state.status != LobbyState.Status.IN_MATCH:
		return
	if not position.is_finite():
		return
	_apply_character_movement(_peer_to_player[sender], position)


func _apply_color_change(player_id: String, color_id: StringName) -> void:
	if _state == null:
		return
	var player: PlayerInfo = _state.find_player(player_id)
	if player == null or player.color_id == color_id:
		return
	var change_check: LobbyRules.ValidationResult = LobbyRules.change_player_color(_state, player_id, color_id)
	if not change_check.ok:
		return
	_broadcast_state()
	lobby_updated.emit(_state.duplicate_state())


func _apply_character_movement(player_id: String, position: Vector2) -> void:
	if _state == null:
		return
	var player: PlayerInfo = _state.find_player(player_id)
	if player == null:
		return
	character_moved.emit(player_id, position)
	for peer_id: int in _get_connected_client_peers():
		sync_character_position.rpc_id(peer_id, player_id, position)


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


func _on_connected_to_host() -> void:
	if _peer != null and multiplayer.multiplayer_peer == _peer and _is_connecting and not _is_host:
		request_join.rpc_id(1, _pending_code, _local_id, _pending_name)


func _on_connection_failed() -> void:
	if _peer != null and multiplayer.multiplayer_peer == _peer and not _is_host:
		_fail_join(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)


func _on_host_disconnected() -> void:
	if _peer == null or multiplayer.multiplayer_peer != _peer or _is_host:
		return
	var was_joined: bool = _is_joined
	_cleanup()
	if was_joined:
		lobby_closed.emit(HOST_LEFT_REASON)
	else:
		join_failed.emit(LobbyRules.ERR_LOBBY_NOT_FOUND, LobbyRules.MSG_LOBBY_NOT_FOUND)


@rpc("authority", "call_remote", "reliable")
func accept_join(state_dict: Dictionary) -> void:
	if _is_host or not _is_connecting:
		return
	_is_connecting = false
	_is_joined = true
	_state = LobbyState.from_dict(state_dict)
	lobby_joined.emit(_state.duplicate_state())


@rpc("authority", "call_remote", "reliable")
func reject_join(code: StringName, message: String) -> void:
	if not _is_host:
		_fail_join(code, message)


@rpc("authority", "call_remote", "reliable")
func sync_lobby_state(state_dict: Dictionary) -> void:
	if not _is_host and _is_joined:
		_state = LobbyState.from_dict(state_dict)
		lobby_updated.emit(_state.duplicate_state())


# runs in client only
@rpc("authority", "call_remote", "unreliable_ordered")
func sync_character_position(player_id: String, position: Vector2) -> void:
	if not _is_host and _is_joined:
		character_moved.emit(player_id, position)


@rpc("authority", "call_remote", "reliable")
func notify_match_started(state_dict: Dictionary, assigned_role: int) -> void:
	if not _is_host and _is_joined and RoleRules.is_valid_assigned_role(assigned_role):
		_state = LobbyState.from_dict(state_dict)
		match_started.emit(_state.duplicate_state(), assigned_role as RoleRules.Role)


@rpc("authority", "call_remote", "reliable")
func notify_lobby_closed(reason: String) -> void:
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
	_host_notice = ""
	_peer_to_player.clear()
	_reject_timers.clear()
	_match_roles.clear()
	_situation = null


func _fail_join(code: StringName, message: String) -> void:
	_cleanup()
	join_failed.emit(code, message)
