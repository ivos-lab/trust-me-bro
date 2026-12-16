extends Node

signal lobby_created(state: LobbyState)
signal lobby_joined(state: LobbyState)
signal lobby_updated(state: LobbyState)
signal join_failed(code: StringName, message: String)
signal match_started(state: LobbyState, local_role: RoleRules.Role)
signal lobby_closed(reason: String)
signal match_ended(reason: StringName)

# Fixed child name guarantees identical /root/NetworkManager/Transport RPC paths across peers.
const TRANSPORT_NODE_NAME: StringName = &"Transport"
const ERR_NO_TRANSPORT: StringName = &"NO_TRANSPORT"

var local_player_id: StringName = &""
# shortcut: placeholder display name until a dedicated Profile scene/service exists; replace with profile lookup.
var local_display_name: String = ""
var _transport: NetworkTransport = null


func _ready() -> void:
	var crypto: Crypto = Crypto.new()
	local_player_id = StringName("player_" + crypto.generate_random_bytes(8).hex_encode())
	var suffix: int = int(local_player_id.substr(7, 4).hex_to_int()) % 900 + 100
	local_display_name = "Player %d" % suffix
	set_transport(LanTransport.new())


func set_transport(transport: NetworkTransport) -> void:
	if _transport != null:
		_transport.leave_lobby()
		remove_child(_transport)
		_transport.queue_free()
		_transport = null

	_transport = transport
	if _transport == null:
		return

	_transport.name = TRANSPORT_NODE_NAME
	add_child(_transport)
	_transport.lobby_created.connect(lobby_created.emit)
	_transport.lobby_joined.connect(lobby_joined.emit)
	_transport.lobby_updated.connect(lobby_updated.emit)
	_transport.join_failed.connect(join_failed.emit)
	_transport.match_started.connect(match_started.emit)
	_transport.lobby_closed.connect(lobby_closed.emit)
	_transport.match_ended.connect(match_ended.emit)


func create_lobby() -> void:
	if not _ensure_transport():
		return
	_transport.create_lobby(local_player_id, local_display_name)


func join_lobby(lobby_code: String, host_ip: String = "") -> void:
	if not _ensure_transport():
		return
	_transport.join_lobby(local_player_id, lobby_code, local_display_name, host_ip)


func select_color(color_id: StringName) -> void:
	if _transport != null:
		_transport.select_color(color_id)


func leave_lobby() -> void:
	if _transport != null:
		_transport.leave_lobby()


# TEMP: debug-only way to simulate a dropped connection; remove once drops are tested on real phones.
func debug_drop_connection() -> void:
	if _transport != null:
		_transport.debug_drop_connection()


func start_match() -> void:
	if _transport != null:
		_transport.start_match()


func get_host_addresses() -> PackedStringArray:
	return _transport.get_host_addresses() if _transport != null else PackedStringArray()


func get_host_notice() -> String:
	return _transport.get_host_notice() if _transport != null else ""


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


func _ensure_transport() -> bool:
	if _transport != null:
		return true
	join_failed.emit(ERR_NO_TRANSPORT, "No network transport available")
	return false
