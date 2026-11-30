class_name NetworkTransport
extends Node

# Base transport contract implemented by LanTransport and future SpacetimeTransport.

@warning_ignore("unused_signal")
signal lobby_created(state: LobbyState)
@warning_ignore("unused_signal")
signal lobby_joined(state: LobbyState)
@warning_ignore("unused_signal")
signal lobby_updated(state: LobbyState)
@warning_ignore("unused_signal")
signal join_failed(code: String, message: String)
@warning_ignore("unused_signal")
signal match_started(state: LobbyState)
@warning_ignore("unused_signal")
signal lobby_closed(reason: String)


func create_lobby(_local_player_id: String, _display_name: String) -> void:
	push_error("NetworkTransport.create_lobby() not implemented.")


func join_lobby(_local_player_id: String, _lobby_code: String, _display_name: String, _host_ip: String = "") -> void:
	push_error("NetworkTransport.join_lobby() not implemented.")


func leave_lobby() -> void:
	push_error("NetworkTransport.leave_lobby() not implemented.")


func start_match() -> void:
	push_error("NetworkTransport.start_match() not implemented.")


# Non-LAN transports leave this empty so the UI hides LAN IP instructions automatically.
func get_host_addresses() -> PackedStringArray:
	return PackedStringArray()
