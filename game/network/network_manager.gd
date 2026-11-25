extends Node

signal lobby_created(state: LobbyState)
signal lobby_joined(state: LobbyState)
signal lobby_updated(state: LobbyState)
signal join_failed(code: String, message: String)
signal match_started(state: LobbyState)
signal lobby_closed(reason: String)

const TRANSPORT_NODE_NAME: String = "Transport"

var local_player_id: String = ""
# shortcut: placeholder display name until a dedicated Profile scene/service exists; replace with profile lookup.
var local_display_name: String = ""
var _transport: NetworkTransport = null


func _ready() -> void:
	var crypto: Crypto = Crypto.new()
	local_player_id = "player_" + crypto.generate_random_bytes(8).hex_encode()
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


func create_lobby(display_name: String = "") -> void:
	if _transport == null:
		join_failed.emit("NO_TRANSPORT", "No network transport available")
		return
	var resolved_name: String = local_display_name if display_name.is_empty() else display_name
	_transport.create_lobby(local_player_id, resolved_name)


func join_lobby(lobby_code: String, display_name: String = "", host_ip: String = "") -> void:
	if _transport == null:
		join_failed.emit("NO_TRANSPORT", "No network transport available")
		return
	var resolved_name: String = local_display_name if display_name.is_empty() else display_name
	_transport.join_lobby(local_player_id, lobby_code, resolved_name, host_ip)


func leave_lobby() -> void:
	if _transport != null:
		_transport.leave_lobby()


func start_match() -> void:
	if _transport != null:
		_transport.start_match()


func get_lobby_state() -> LobbyState:
	return _transport.get_lobby_state() if _transport != null else null


func get_local_player_id() -> String:
	return local_player_id


func get_host_addresses() -> PackedStringArray:
	return _transport.get_host_addresses() if _transport != null else PackedStringArray()


func is_host() -> bool:
	return _transport.is_host() if _transport != null else false
