# gdlint: disable=max-public-methods,max-file-lines
# 12 NetworkTransport overrides + 14 public @rpc handlers exceed gdlint's 20-method cap; ENet and
# handover stay together in one node until split after real-phone testing.
class_name LanTransport
extends NetworkTransport

## LAN P2P transport over ENet (host phone acts as Peer 1 authority).
## Mounted at /root/NetworkManager/Transport so @rpc node paths match across peers.
## Delegates Wi-Fi UDP discovery to LanDiscovery; this file owns only ENet + lobby RPCs.

# Fixed ENet UDP port adjacent to DISCOVERY_PORT, outside well-known ranges.
const ENET_PORT := 42425
# Headroom above 6 lets extra/late joiners connect long enough to receive a rejection reason.
const MAX_ENET_PEERS := 16
# Long enough for a school Wi-Fi handshake, short enough that a wrong code fails quickly.
const CONNECT_TIMEOUT_SEC := 5.0
# Gives reliable rejection RPCs time to flush before the host disconnects an unadmitted peer.
const REJECT_DISCONNECT_SEC := 1.0
# Keeps the host peer open briefly after match end so notify_match_ended reaches clients instead
# of triggering handover.
const MATCH_END_FLUSH_SEC := 3.0
# Keeps a departing host peer open briefly so notify_handover reaches clients before close().
const HANDOVER_FLUSH_SEC := 0.06
# Fallback cap for intentional leave: covers 1-2 ENet retransmits while staying below grace time.
const LEAVE_FLUSH_SEC := 1.5
# Allows a localhost or busy-socket handover host to retry binding while the old host closes.
const HOST_BIND_RETRY_SEC := 0.5
const HOST_BIND_RETRY_INTERVAL_SEC := 0.03
# Spaces retries so a phone returning before its drop is noticed is accepted on a later try.
const REJOIN_RETRY_SEC := 1.0
# A rejoin attempt with no answer gives up fast so one dead host cannot spend the whole window.
const REJOIN_CONNECT_TIMEOUT_SEC := 1.5
# TEMP: first-guess ENet timeouts (defaults wait 5-30 s); replace with values tuned on phones.
const ENET_TIMEOUT_LIMIT := 32
const ENET_TIMEOUT_MIN_MS := 3000
const ENET_TIMEOUT_MAX_MS := 5000
# TEMP: placeholder spread between ENET_TIMEOUT_MIN_MS and ENET_TIMEOUT_MAX_MS; tune on phones.
const STEP_DOWN_WINDOW_SEC := 2.5
const HOST_LEFT_REASON := "Host left the lobby"
const MATCH_LOST_REASON := "Lost connection to the match"
const HOST_START_FAILED_MSG := "Couldn't open the lobby. Please try again."

# TEMP: fixed default topic; replace once the host can choose a topic.
const DEFAULT_TOPIC := &"virus"

var _discovery := LanDiscovery.new()
var _peer: ENetMultiplayerPeer = null
var _state: LobbyState = null
var _local_id := &""
var _pending_code := ""
var _pending_name := ""
var _is_host := false
var _is_joined := false
var _is_connecting := false
var _connect_elapsed := 0.0
# Client side: what a phone needs to reclaim its seat. _cleanup() must not clear these,
# because every retry runs _cleanup() through _start_join().
var _rejoin_code := ""
var _rejoin_name := ""
var _is_rejoining := false
var _rejoin_retry_left := 0.0
# Counts the whole rejoin window; LobbyRules.DROP_GRACE_SEC after the drop, the phone gives up.
var _rejoin_elapsed := 0.0
# Client side, for host handover: last synced state and whether this phone is next in line.
var _handover_state: LobbyState = null
var _is_handover_candidate := false
# Client side: non-empty when the host announced a planned handover to this player ID.
var _planned_handover_host_id := &""
# Client side: secret role table and situation ID held only by the next-in-line host.
var _role_backup: Dictionary[StringName, RoleRules.Role] = {}
var _situation_topic_backup := &""
var _situation_id_backup := &""
# Maps admitted ENet peer IDs -> player IDs so broadcasts never reach unadmitted peers.
var _peer_to_player: Dictionary[int, StringName] = {}
var _reject_timers: Dictionary[int, float] = {}
# Host side: seconds left before a Reconnecting seat becomes Out (keyed by player ID).
var _drop_timers: Dictionary[StringName, float] = {}
# Host side: timestamps (seconds) of recent client drops, to detect simultaneous drops.
var _recent_drop_times: Array[float] = []
# Host side: the player who currently holds the role table backup.
var _backup_holder := &""
# Host-only secret role map; never serialized into LobbyState or broadcast to peers.
var _match_roles: Dictionary[StringName, RoleRules.Role] = {}
# Host-only: holds the factuality so it won't be sent to other players.
var _situation: SituationResource = null
var _situation_topic := &""
var _situation_id := &""
# Keeps the peer open briefly after match end or intentional leave until peers disconnect.
var _is_ending_match := false
var _is_leaving_match := false
var _close_flush_left := 0.0
# Host side: keeps the peer open briefly during planned handover until clients disconnect.
var _is_closing_for_handover := false
var _handover_close_left := 0.0
var _handover_close_rejoin := false
var _handover_rejoin_code := ""
var _handover_rejoin_name := ""
# Next-host side: retries ENET_PORT bind briefly if the departing host still holds the port.
var _pending_host_state: LobbyState = null
var _pending_host_roles: Dictionary[StringName, RoleRules.Role] = {}
var _pending_host_topic := &""
var _pending_host_situation_id := &""
var _host_bind_retry_left := 0.0
var _host_bind_attempt_cooldown := 0.0
# Host side after handover: stays true until at least one Reconnecting player rejoins.
var _is_waiting_for_first_rejoin := false
# Host side after handover: an end_match() reason held until the first phone rejoins.
var _pending_end_reason := &""


func _ready() -> void:
	_discovery.host_found.connect(_on_discovery_host_found)
	_discovery.timed_out.connect(_on_discovery_timed_out)

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_host)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_host_disconnected)


func _process(delta: float) -> void:
	_discovery.poll(delta)
	if _is_ending_match or _is_leaving_match:
		_tick_close_flush(delta)
		return
	if _is_host:
		if _is_closing_for_handover:
			_tick_handover_close(delta)
			return
		_tick_reject_timers(delta)
		_tick_drop_timers(delta)
	else:
		if _pending_host_state != null:
			_tick_host_bind_retry(delta)
			return
		if _is_connecting and _peer != null:
			_connect_elapsed += delta
			var connect_limit: float = (
				REJOIN_CONNECT_TIMEOUT_SEC if _is_rejoining else CONNECT_TIMEOUT_SEC
			)
			if _connect_elapsed >= connect_limit:
				_fail_join(LobbyRules.MSG_LOBBY_NOT_FOUND)
		if _is_rejoining:
			_tick_rejoin(delta)


func _exit_tree() -> void:
	_cleanup()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_begin_planned_handover(false)
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_begin_planned_handover(true)


# --- Transport API ---


func create_lobby(local_player_id: StringName, display_name: String) -> void:
	var name_check: LobbyRules.ValidationResult = LobbyRules.validate_display_name(display_name)
	if not name_check.ok:
		join_failed.emit(name_check.message)
		return

	_stop_rejoin()
	_cleanup()
	var enet := ENetMultiplayerPeer.new()
	if enet.create_server(ENET_PORT, MAX_ENET_PEERS) != OK:
		push_warning("LanTransport: could not start ENet host on port %d." % ENET_PORT)
		join_failed.emit(HOST_START_FAILED_MSG)
		return

	_peer = enet
	multiplayer.multiplayer_peer = _peer

	_state = LobbyRules.create_lobby(local_player_id, name_check.value)

	_local_id = local_player_id
	_is_host = true
	_is_joined = true
	_peer_to_player = {1: local_player_id}
	if not _discovery.start_host(_state.lobby_code, ENET_PORT):
		_cleanup()
		join_failed.emit(HOST_START_FAILED_MSG)
		return
	lobby_created.emit(_state.duplicate_state())


func join_lobby(local_player_id: StringName, lobby_code: String, display_name: String) -> void:
	# A player who picks a new lobby gives up the old seat.
	_stop_rejoin()
	_start_join(local_player_id, lobby_code, display_name)


func select_color(color_id: StringName) -> void:
	if _is_host:
		_apply_color_change(_local_id, color_id)
	elif _is_joined and _peer != null:
		request_color_change.rpc_id(1, color_id)


func send_character_position(position: Vector2) -> void:
	if _is_host:
		_apply_character_movement(_local_id, position)
	elif _is_joined and _peer != null:
		request_character_move.rpc_id(1, position)


func leave_lobby() -> void:
	var was_active: bool = _is_joined or _is_connecting or _is_rejoining
	if not was_active:
		return
	var was_in_match: bool = _state != null and _state.status == LobbyState.Status.IN_MATCH
	var was_joined: bool = _is_joined
	_stop_rejoin()

	if was_in_match and was_joined and _peer != null:
		if _is_host:
			_leave_match_as_host()
		else:
			_leave_match_as_client()
		lobby_closed.emit("")
		return

	if _is_host and _peer != null and not was_in_match:
		for peer_id: int in _get_connected_client_peers():
			notify_lobby_closed.rpc_id(peer_id, HOST_LEFT_REASON)
		_flush_peer()

	_cleanup()
	lobby_closed.emit("")


func start_match() -> void:
	if not _is_host or not LobbyRules.can_start_match(_state, _local_id):
		return

	var player_ids: Array[StringName] = []
	for player: PlayerInfo in _state.players:
		player_ids.append(player.id)

	var roles: Dictionary[StringName, RoleRules.Role] = RoleRules.assign_roles(player_ids)
	if roles.size() != _state.players.size() or not roles.has(_local_id):
		return

	var situation_id: StringName = SituationLoader.pick_situation_id(DEFAULT_TOPIC)
	var situation: SituationResource = SituationLoader.load_situation_by_id(
		DEFAULT_TOPIC, situation_id
	)
	if situation == null:
		return

	if not LobbyRules.start_match(_state, _local_id):
		return

	_match_roles = roles
	_situation = situation
	_situation_topic = DEFAULT_TOPIC
	_situation_id = situation_id
	var snapshot: Dictionary = _state.to_dict()
	for peer_id: int in _get_connected_client_peers():
		var peer_player_id: StringName = _peer_to_player[peer_id]
		var peer_role: RoleRules.Role = _match_roles.get(peer_player_id, RoleRules.Role.NONE)
		if RoleRules.is_valid_assigned_role(peer_role):
			notify_match_started.rpc_id(peer_id, snapshot, int(peer_role))
	_sync_role_backup()
	match_started.emit(_state.duplicate_state(), _match_roles[_local_id])


## Host only. Ends the match for every phone; reason is a LobbyRules.END_REASON_* code.
func end_match(reason: StringName) -> void:
	if not _is_host or _is_closing_for_handover or _is_leaving_match or _state == null:
		return
	if _state.status != LobbyState.Status.IN_MATCH:
		return
	if _is_waiting_for_first_rejoin:
		_pending_end_reason = reason
		return
	_end_match(reason)


## Returns the player id of an admitted peer, or &"" for a peer the host never admitted.
## Only the host fills _peer_to_player, so on a client phone this always returns &"".
func get_player_id(peer_id: int) -> StringName:
	return _peer_to_player.get(peer_id, &"")


func get_player(player_id: StringName) -> PlayerInfo:
	return _state.find_player(player_id) if _state != null else null


## Host only. Returns NONE on every other phone and for an unknown player.
func get_player_role(player_id: StringName) -> RoleRules.Role:
	return _match_roles.get(player_id, RoleRules.Role.NONE) if _is_host else RoleRules.Role.NONE


## Host only. Returns the peer that holds the role backup, or 0 while no phone does.
func get_next_host_peer_id() -> int:
	if not _is_host or _backup_holder.is_empty():
		return 0
	return maxi(_find_peer_of(_backup_holder), 0)


func is_host() -> bool:
	return _is_host


func get_admitted_peer_ids() -> Array[int]:
	if not _is_host:
		return []
	return _get_connected_client_peers()


func get_host_situation() -> SituationResource:
	return _situation if _is_host else null


# TEMP: debug-only drop simulation; remove with NetworkManager.debug_drop_connection.
func debug_drop_connection() -> void:
	if _peer != null and not _is_host:
		_peer.disconnect_peer(1)


# --- Client to host RPCs ---

@rpc("any_peer", "call_remote", "reliable")
func request_join(submitted_code: String, player_id: StringName, display_name: String) -> void:
	if not _is_host_accepting_rpcs():
		return
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or _peer_to_player.has(sender) or _reject_timers.has(sender):
		return

	if _state.status == LobbyState.Status.LOBBY:
		var add_check: LobbyRules.ValidationResult = LobbyRules.add_player(
			_state, submitted_code, player_id, display_name
		)
		if not add_check.ok:
			_reject_peer(sender, add_check.message)
			return
		_peer_to_player[sender] = StringName(add_check.value)
	elif _state.status == LobbyState.Status.IN_MATCH:
		var rejoin_check: LobbyRules.ValidationResult = LobbyRules.rejoin_player(
			_state, submitted_code, player_id
		)
		if not rejoin_check.ok:
			_reject_peer(sender, rejoin_check.message)
			return
		_peer_to_player[sender] = StringName(rejoin_check.value)
		_drop_timers.erase(StringName(rejoin_check.value))
		_is_waiting_for_first_rejoin = false

	accept_join.rpc_id(sender, _state.to_dict())
	_sync_role_backup()
	_broadcast_state(sender)
	lobby_updated.emit(_state.duplicate_state())
	_end_match_held_for_rejoin()


@rpc("any_peer", "call_remote", "reliable")
func request_color_change(color_id: StringName) -> void:
	if not _is_host_accepting_rpcs():
		return
	var sender := _get_admitted_sender()
	if sender <= 0:
		return
	_apply_color_change(_peer_to_player[sender], color_id)


@rpc("any_peer", "call_remote", "reliable")
func request_leave_match() -> void:
	if not _is_host_accepting_rpcs() or _state.status != LobbyState.Status.IN_MATCH:
		return
	var sender := _get_admitted_sender()
	if sender <= 0:
		return

	var player_id: StringName = _peer_to_player[sender]
	_peer_to_player.erase(sender)
	_drop_timers.erase(player_id)
	if _peer != null and multiplayer.get_peers().has(sender):
		_peer.disconnect_peer(sender, false)
	if not LobbyRules.leave_player(_state, player_id):
		return

	_broadcast_seat_out()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func request_character_move(position: Vector2) -> void:
	if not _is_host_accepting_rpcs():
		return
	if _state.status != LobbyState.Status.IN_MATCH and _state.status != LobbyState.Status.LOBBY:
		return
	var sender := _get_admitted_sender()
	if sender <= 0 or not position.is_finite():
		return
	_apply_character_movement(_peer_to_player[sender], position)


# --- Host to client RPCs ---

@rpc("authority", "call_remote", "reliable")
func accept_join(state_dict: Dictionary) -> void:
	if _is_host or not _is_connecting:
		return
	_is_connecting = false
	_is_joined = true
	_is_rejoining = false
	_rejoin_code = _pending_code
	_rejoin_name = _pending_name
	_rejoin_elapsed = 0.0
	_handover_state = null
	_is_handover_candidate = false
	_planned_handover_host_id = &""
	# The host re-sends the role table right after this if this phone is still next in line.
	_role_backup.clear()
	_situation_topic_backup = &""
	_situation_id_backup = &""
	_state = LobbyState.from_dict(state_dict)
	lobby_joined.emit(_state.duplicate_state())


@rpc("authority", "call_remote", "reliable")
func reject_join(message: String) -> void:
	if not _is_host:
		_fail_join(message)


@rpc("authority", "call_remote", "reliable")
func sync_lobby_state(state_dict: Dictionary) -> void:
	if not _is_host and _is_joined:
		_state = LobbyState.from_dict(state_dict)
		lobby_updated.emit(_state.duplicate_state())


@rpc("authority", "call_remote", "unreliable_ordered")
func sync_character_position(player_id: StringName, position: Vector2) -> void:
	if not _is_host and _is_joined:
		character_moved.emit(player_id, position)


@rpc("authority", "call_remote", "reliable")
func notify_match_started(state_dict: Dictionary, assigned_role: int) -> void:
	if not _is_host and _is_joined and RoleRules.is_valid_assigned_role(assigned_role):
		_state = LobbyState.from_dict(state_dict)
		match_started.emit(_state.duplicate_state(), assigned_role as RoleRules.Role)


@rpc("authority", "call_remote", "reliable")
func notify_match_ended(reason: StringName) -> void:
	if not _is_host and _is_joined:
		_stop_rejoin()
		_cleanup()
		match_ended.emit(reason)


# Holds the role table and situation ID in memory only; nothing shows them.
@rpc("authority", "call_remote", "reliable")
func sync_role_backup(
	serialized_roles: Dictionary, topic_id: StringName = &"", situation_id: StringName = &""
) -> void:
	if _is_host or not _is_joined:
		return
	_role_backup.clear()
	for raw_id: Variant in serialized_roles.keys():
		var role := int(serialized_roles[raw_id])
		if RoleRules.is_valid_assigned_role(role):
			_role_backup[StringName(str(raw_id))] = role as RoleRules.Role
	_situation_topic_backup = topic_id
	_situation_id_backup = situation_id


@rpc("authority", "call_remote", "reliable")
func notify_role_backup_discarded() -> void:
	if not _is_host:
		_role_backup.clear()
		_situation_topic_backup = &""
		_situation_id_backup = &""


@rpc("authority", "call_remote", "reliable")
func notify_lobby_closed(reason: String) -> void:
	if not _is_host and _is_joined:
		_stop_rejoin()
		_cleanup()
		lobby_closed.emit(reason)


# Planned handover from the departing host; never carries roles.
@rpc("authority", "call_remote", "reliable")
func notify_handover(next_host_id: StringName) -> void:
	if _is_host or not _is_joined or _state == null or _state.status != LobbyState.Status.IN_MATCH:
		return
	if (
		next_host_id == _local_id
		and LobbyRules.pick_next_host(_state) == _local_id
		and not _role_backup.is_empty()
	):
		_handover_state = _state
		_become_host()
		return
	_planned_handover_host_id = next_host_id


# --- Host (Peer 1) ---


# Gives both ends the same short ENet timeouts so a dead phone is noticed in seconds.
func _on_peer_connected(peer_id: int) -> void:
	if _peer == null or multiplayer.multiplayer_peer != _peer:
		return
	var packet_peer: ENetPacketPeer = _peer.get_peer(peer_id)
	if packet_peer != null:
		packet_peer.set_timeout(ENET_TIMEOUT_LIMIT, ENET_TIMEOUT_MIN_MS, ENET_TIMEOUT_MAX_MS)


func _on_peer_disconnected(peer_id: int) -> void:
	_reject_timers.erase(peer_id)
	if (
		_peer == null
		or multiplayer.multiplayer_peer != _peer
		or not _is_host
		or not _peer_to_player.has(peer_id)
	):
		return

	var player_id: StringName = _peer_to_player[peer_id]
	_peer_to_player.erase(peer_id)
	if _is_ending_match or _is_closing_for_handover or _is_leaving_match:
		# Defer closing _peer until the flush tick on the next frame, outside this signal emission.
		return

	# In the lobby the seat is removed; in a match it is held for DROP_GRACE_SEC.
	var recent_drop_count := 0
	if _state.status == LobbyState.Status.LOBBY:
		_state.remove_player(player_id)
	elif LobbyRules.drop_player(_state, player_id):
		_drop_timers[player_id] = LobbyRules.DROP_GRACE_SEC
		recent_drop_count = _record_client_drop()

	# Nobody is left to tell, and simultaneous drops point to the host's own network.
	if LobbyRules.should_step_down(_state, recent_drop_count):
		# Stop answering the lobby code now, so no phone is sent to a host that is about to close.
		_discovery.stop()
		_step_down.call_deferred()
		return

	_sync_role_backup()
	_broadcast_state()
	lobby_updated.emit(_state.duplicate_state())


func _record_client_drop() -> int:
	var now_sec: float = Time.get_ticks_msec() / 1000.0
	var kept: Array[float] = []
	for drop_time: float in _recent_drop_times:
		if now_sec - drop_time <= STEP_DOWN_WINDOW_SEC:
			kept.append(drop_time)
	kept.append(now_sec)
	_recent_drop_times = kept
	return _recent_drop_times.size()


# Announces an intentional host exit to admitted clients so the next host takes over immediately.
func _begin_planned_handover(rejoin_after: bool) -> bool:
	if (
		not _is_host
		or _peer == null
		or _is_ending_match
		or _is_closing_for_handover
		or _state == null
		or _state.status != LobbyState.Status.IN_MATCH
	):
		return false
	var next_host_id: StringName = LobbyRules.pick_next_host(_state)
	if next_host_id.is_empty():
		return false
	var host_seat: PlayerInfo = _state.find_player(_local_id)
	if rejoin_after and host_seat == null:
		return false

	_sync_role_backup()
	handover_starting.emit()
	_is_closing_for_handover = true
	_is_joined = false
	_discovery.stop()
	_drop_timers.clear()
	_handover_close_rejoin = rejoin_after
	_handover_rejoin_code = _state.lobby_code if rejoin_after else ""
	_handover_rejoin_name = host_seat.display_name if rejoin_after and host_seat != null else ""

	var client_peers: Array[int] = _get_connected_client_peers()
	for peer_id: int in client_peers:
		notify_handover.rpc_id(peer_id, next_host_id)
	if _peer.host != null:
		_peer.host.flush()

	if client_peers.is_empty():
		_finish_handover_close()
	else:
		_handover_close_left = HANDOVER_FLUSH_SEC
	return true


func _tick_handover_close(delta: float) -> void:
	_handover_close_left -= delta
	if _handover_close_left <= 0.0 or _get_connected_client_peers().is_empty():
		_finish_handover_close()


func _finish_handover_close() -> void:
	var rejoin_after: bool = _handover_close_rejoin
	var rejoin_code: String = _handover_rejoin_code
	var rejoin_name: String = _handover_rejoin_name
	_cleanup()
	if rejoin_after and not rejoin_code.is_empty():
		_rejoin_code = rejoin_code
		_rejoin_name = rejoin_name
		_start_rejoin()


# The host lost every client at once, so it steps down: the next host takes over under the same
# lobby code and this phone rejoins as a Reconnecting seat. Deferred because it closes the peer
# that is still emitting the disconnect.
func _step_down() -> void:
	if not _is_host or _state == null or not LobbyRules.is_host_alone(_state):
		return
	_stop_hosting_to_rejoin()


func _stop_hosting_to_rejoin() -> void:
	if _state == null:
		return
	var host_seat: PlayerInfo = _state.find_player(_local_id)
	if host_seat == null:
		return
	_rejoin_code = _state.lobby_code
	_rejoin_name = host_seat.display_name
	# _cleanup() also wipes the role table, so a phone that is no longer host holds no one else's role.
	_cleanup()
	_start_rejoin()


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


func _reject_peer(peer_id: int, message: String) -> void:
	reject_join.rpc_id(peer_id, message)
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


func _tick_drop_timers(delta: float) -> void:
	if _drop_timers.is_empty():
		return
	var expired: Array[StringName] = []
	for player_id: StringName in _drop_timers.keys():
		var remaining: float = _drop_timers[player_id] - delta
		if remaining <= 0.0:
			expired.append(player_id)
		else:
			_drop_timers[player_id] = remaining

	for player_id: StringName in expired:
		_drop_timers.erase(player_id)
		_expire_seat(player_id)


# A seat whose grace ran out becomes Out for good; losing the Peddler ends the match.
func _expire_seat(player_id: StringName) -> void:
	if _is_ending_match or _state == null or not LobbyRules.expire_drop(_state, player_id):
		return
	# Before anyone rejoins a handover host, do not judge match outcome (prevents false wins).
	if _is_waiting_for_first_rejoin:
		if not _has_reconnecting_seat():
			_cleanup()
			lobby_closed.emit(MATCH_LOST_REASON)
		return
	_broadcast_seat_out()


func _broadcast_seat_out() -> void:
	_sync_role_backup()
	_broadcast_state()
	lobby_updated.emit(_state.duplicate_state())
	if LobbyRules.get_match_outcome(_state, _match_roles) == LobbyRules.MatchOutcome.CITIZENS_WIN:
		_end_match(LobbyRules.END_REASON_PEDDLER_OUT)


func _has_reconnecting_seat() -> bool:
	if _state == null:
		return false
	for player: PlayerInfo in _state.players:
		if player.connection_state == PlayerInfo.ConnectionState.RECONNECTING:
			return true
	return false


func _end_match(reason: StringName) -> void:
	if _is_ending_match:
		return
	var should_emit_local := _is_joined
	_is_ending_match = true
	_is_leaving_match = false
	_close_flush_left = 0.0
	_is_joined = false
	_discovery.stop()
	_drop_timers.clear()
	var client_peers := _get_connected_client_peers()
	for peer_id: int in client_peers:
		notify_match_ended.rpc_id(peer_id, reason)
	_flush_peer()
	if client_peers.is_empty():
		_cleanup()
	else:
		_close_flush_left = MATCH_END_FLUSH_SEC
	if should_emit_local:
		match_ended.emit(reason)


func _end_match_held_for_rejoin() -> void:
	if not _pending_end_reason.is_empty():
		_end_match(_pending_end_reason)


func _leave_match_as_host() -> void:
	LobbyRules.leave_player(_state, _local_id)
	_broadcast_state()
	if LobbyRules.get_match_outcome(_state, _match_roles) == LobbyRules.MatchOutcome.CITIZENS_WIN:
		_is_joined = false
		_end_match(LobbyRules.END_REASON_PEDDLER_OUT)
		return
	if _begin_planned_handover(false):
		return
	_is_joined = false
	_discovery.stop()
	_drop_timers.clear()
	var client_peers := _get_connected_client_peers()
	if client_peers.is_empty():
		_cleanup()
		return
	for peer_id: int in client_peers:
		var packet_peer: ENetPacketPeer = _peer.get_peer(peer_id)
		if packet_peer != null:
			# Disconnect after ENet flushes the state update so clients see the host as Out.
			packet_peer.peer_disconnect_later()
	_flush_peer()
	_is_leaving_match = true
	_close_flush_left = LEAVE_FLUSH_SEC


func _find_peer_of(player_id: StringName) -> int:
	for peer_id: int in _peer_to_player.keys():
		if peer_id != 1 and _peer_to_player[peer_id] == player_id:
			return peer_id
	return -1


# Keeps exactly one phone (the next host) holding the secret role table for handover.
func _sync_role_backup() -> void:
	if not _is_host or _state == null or _match_roles.is_empty():
		return
	var next_host: StringName = LobbyRules.pick_next_host(_state)
	if next_host == _backup_holder:
		return

	var old_peer: int = _find_peer_of(_backup_holder)
	if old_peer > 0:
		notify_role_backup_discarded.rpc_id(old_peer)
	_backup_holder = &""

	var next_peer: int = _find_peer_of(next_host)
	if next_peer <= 0:
		return
	var serialized := {}
	for player_id: StringName in _match_roles.keys():
		serialized[String(player_id)] = int(_match_roles[player_id])
	sync_role_backup.rpc_id(next_peer, serialized, _situation_topic, _situation_id)
	_backup_holder = next_host


func _is_host_accepting_rpcs() -> bool:
	return (
		_is_host
		and not _is_ending_match
		and not _is_closing_for_handover
		and not _is_leaving_match
		and _state != null
		and multiplayer.is_server()
	)


func _get_admitted_sender() -> int:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0 or not _peer_to_player.has(sender):
		return 0
	return sender


func _apply_color_change(player_id: StringName, color_id: StringName) -> void:
	if _state == null:
		return
	var player: PlayerInfo = _state.find_player(player_id)
	if player == null or player.color_id == color_id:
		return
	var change_check: LobbyRules.ValidationResult = LobbyRules.change_player_color(
		_state, player_id, color_id
	)
	if not change_check.ok:
		return
	_broadcast_state()
	lobby_updated.emit(_state.duplicate_state())


func _apply_character_movement(player_id: StringName, position: Vector2) -> void:
	if _state == null:
		return
	var player: PlayerInfo = _state.find_player(player_id)
	if player == null:
		return
	character_moved.emit(player_id, position)
	for peer_id: int in _get_connected_client_peers():
		sync_character_position.rpc_id(peer_id, player_id, position)


# --- Client ---


func _start_join(local_player_id: StringName, lobby_code: String, display_name: String) -> void:
	# Rejoining matches by player_id and may carry a host-numbered name containing parentheses.
	var resolved_name := display_name
	if not _is_rejoining:
		var name_check: LobbyRules.ValidationResult = LobbyRules.validate_display_name(display_name)
		if not name_check.ok:
			join_failed.emit(name_check.message)
			return
		resolved_name = name_check.value

	var code_check: LobbyRules.ValidationResult = LobbyRules.validate_lobby_code(lobby_code)
	if not code_check.ok:
		join_failed.emit(code_check.message)
		return

	_cleanup()
	_local_id = local_player_id
	_pending_code = code_check.value
	_pending_name = resolved_name
	_is_connecting = true

	if not _discovery.start_client(code_check.value):
		_fail_join(LobbyRules.MSG_LOBBY_NOT_FOUND)


func _on_discovery_host_found(host_ip: String, port: int) -> void:
	if _is_connecting and not _is_host:
		_connect_enet(host_ip, port)


func _on_discovery_timed_out() -> void:
	if _is_connecting and not _is_host:
		# Nobody answered the lobby code; the next-in-line phone steps up to host.
		if _is_rejoining and _is_handover_candidate:
			_become_host()
			return
		_fail_join(LobbyRules.MSG_LOBBY_NOT_FOUND)


func _connect_enet(host_ip: String, port: int) -> void:
	var enet := ENetMultiplayerPeer.new()
	if enet.create_client(host_ip, port) != OK:
		_fail_join(LobbyRules.MSG_LOBBY_NOT_FOUND)
		return

	_peer = enet
	multiplayer.multiplayer_peer = _peer
	_connect_elapsed = 0.0


func _on_connected_to_host() -> void:
	if _peer != null and multiplayer.multiplayer_peer == _peer and _is_connecting and not _is_host:
		request_join.rpc_id(1, _pending_code, _local_id, _pending_name)


func _on_connection_failed() -> void:
	if _peer != null and multiplayer.multiplayer_peer == _peer and not _is_host:
		_fail_join(LobbyRules.MSG_LOBBY_NOT_FOUND)


func _on_host_disconnected() -> void:
	if _peer == null or multiplayer.multiplayer_peer != _peer or _is_host:
		return
	if _is_leaving_match:
		_cleanup()
		return
	var was_joined: bool = _is_joined
	# Read before _cleanup() wipes _state: only a match in progress is worth coming back to.
	var last_state: LobbyState = _state
	var was_in_match: bool = last_state != null and last_state.status == LobbyState.Status.IN_MATCH
	var planned_next_host: StringName = _planned_handover_host_id
	_cleanup()
	if _is_rejoining:
		# A retry attempt lost the host; the retry timer tries again.
		return
	if was_joined and was_in_match and not _rejoin_code.is_empty():
		_handover_state = last_state
		var expected_host: StringName = (
			planned_next_host
			if not planned_next_host.is_empty()
			else LobbyRules.pick_next_host(last_state)
		)
		# Without a planned handover notice, wait for discovery timeout to distinguish own drop.
		_is_handover_candidate = expected_host == _local_id and not _role_backup.is_empty()
		_start_rejoin()
	elif was_joined:
		lobby_closed.emit(HOST_LEFT_REASON)
	else:
		join_failed.emit(LobbyRules.MSG_LOBBY_NOT_FOUND)


# Rejoin reuses normal join: the host treats a join during a match as a Reconnecting seat rejoin.
func _start_rejoin() -> void:
	_is_rejoining = true
	_rejoin_retry_left = 0.0
	_rejoin_elapsed = 0.0


func _stop_rejoin() -> void:
	_is_rejoining = false
	_rejoin_code = ""
	_rejoin_name = ""
	_rejoin_retry_left = 0.0
	_rejoin_elapsed = 0.0
	_handover_state = null
	_is_handover_candidate = false
	_planned_handover_host_id = &""
	_role_backup.clear()
	_situation_topic_backup = &""
	_situation_id_backup = &""


# Next host opens a new ENet host for the running match under the same lobby code and waits.
func _become_host() -> void:
	var last_state: LobbyState = _handover_state
	var roles: Dictionary[StringName, RoleRules.Role] = _role_backup.duplicate()
	var topic_id: StringName = _situation_topic_backup
	var situation_id: StringName = _situation_id_backup
	_stop_rejoin()
	_cleanup()
	if last_state == null:
		lobby_closed.emit(MATCH_LOST_REASON)
		return
	if not _try_start_host_server(last_state, roles, topic_id, situation_id):
		_pending_host_state = last_state
		_pending_host_roles = roles
		_pending_host_topic = topic_id
		_pending_host_situation_id = situation_id
		_host_bind_retry_left = HOST_BIND_RETRY_SEC
		_host_bind_attempt_cooldown = HOST_BIND_RETRY_INTERVAL_SEC


func _tick_host_bind_retry(delta: float) -> void:
	_host_bind_retry_left -= delta
	_host_bind_attempt_cooldown -= delta
	if _host_bind_attempt_cooldown <= 0.0:
		_host_bind_attempt_cooldown = HOST_BIND_RETRY_INTERVAL_SEC
		if _try_start_host_server(
			_pending_host_state,
			_pending_host_roles,
			_pending_host_topic,
			_pending_host_situation_id
		):
			_clear_pending_host_bind()
			return
	if _host_bind_retry_left <= 0.0:
		_clear_pending_host_bind()
		lobby_closed.emit(MATCH_LOST_REASON)


func _clear_pending_host_bind() -> void:
	_pending_host_state = null
	_pending_host_roles = {}
	_pending_host_topic = &""
	_pending_host_situation_id = &""
	_host_bind_retry_left = 0.0
	_host_bind_attempt_cooldown = 0.0


func _try_start_host_server(
	last_state: LobbyState,
	roles: Dictionary[StringName, RoleRules.Role],
	topic_id: StringName = &"",
	situation_id: StringName = &""
) -> bool:
	var enet := ENetMultiplayerPeer.new()
	if enet.create_server(ENET_PORT, MAX_ENET_PEERS) != OK:
		return false
	if not _discovery.start_host(last_state.lobby_code, ENET_PORT):
		enet.close()
		return false
	_peer = enet
	multiplayer.multiplayer_peer = _peer

	_state = last_state
	if not LobbyRules.take_over_host(_state, _local_id):
		_cleanup()
		lobby_closed.emit(MATCH_LOST_REASON)
		return true

	_is_host = true
	_is_joined = true
	_peer_to_player = {1: _local_id}
	_match_roles = roles.duplicate()
	if not topic_id.is_empty() and not situation_id.is_empty():
		_situation = SituationLoader.load_situation_by_id(topic_id, situation_id)
		if _situation != null:
			_situation_topic = topic_id
			_situation_id = situation_id
	for player: PlayerInfo in _state.players:
		if player.connection_state == PlayerInfo.ConnectionState.RECONNECTING:
			_drop_timers[player.id] = LobbyRules.DROP_GRACE_SEC
	_is_waiting_for_first_rejoin = not _drop_timers.is_empty()
	lobby_updated.emit(_state.duplicate_state())
	# Last, because a match that is already over ends here and clears _state.
	became_host.emit()
	return true


func _leave_match_as_client() -> void:
	_is_joined = false
	_is_leaving_match = true
	_close_flush_left = LEAVE_FLUSH_SEC
	request_leave_match.rpc_id(1)
	_flush_peer()


func _tick_rejoin(delta: float) -> void:
	_rejoin_elapsed += delta
	# Wait for an in-flight attempt to accept, refuse, or time out before checking the window.
	if _is_connecting:
		return
	if _rejoin_elapsed >= LobbyRules.DROP_GRACE_SEC:
		_stop_rejoin()
		lobby_closed.emit(MATCH_LOST_REASON)
		return
	_rejoin_retry_left -= delta
	if _rejoin_retry_left <= 0.0:
		_rejoin_retry_left = REJOIN_RETRY_SEC
		_start_join(_local_id, _rejoin_code, _rejoin_name)


# --- Shared ---


func _flush_peer() -> void:
	if _peer != null and _peer.host != null:
		_peer.host.flush()


func _tick_close_flush(delta: float) -> void:
	_close_flush_left -= delta
	if _close_flush_left <= 0.0 or (_is_host and _get_connected_client_peers().is_empty()):
		_cleanup()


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
	_peer_to_player.clear()
	_reject_timers.clear()
	_drop_timers.clear()
	_recent_drop_times.clear()
	_backup_holder = &""
	_match_roles.clear()
	_is_ending_match = false
	_is_closing_for_handover = false
	_handover_close_left = 0.0
	_handover_close_rejoin = false
	_handover_rejoin_code = ""
	_handover_rejoin_name = ""
	_clear_pending_host_bind()
	_is_waiting_for_first_rejoin = false
	_pending_end_reason = &""
	_planned_handover_host_id = &""
	_situation = null
	_situation_topic = &""
	_situation_id = &""
	_is_leaving_match = false
	_close_flush_left = 0.0


func _fail_join(message: String) -> void:
	_cleanup()
	# While rejoining, a failed attempt is silent; only giving up tells the player.
	if _is_rejoining:
		return
	join_failed.emit(message)
