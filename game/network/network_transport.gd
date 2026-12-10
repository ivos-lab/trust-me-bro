@abstract
class_name NetworkTransport
extends Node

# Base transport contract implemented by LanTransport and future SpacetimeTransport.

# Emitted by concrete transport subclasses (LanTransport, future SpacetimeTransport).
@warning_ignore("unused_signal")
signal lobby_created(state: LobbyState)
@warning_ignore("unused_signal")
signal lobby_joined(state: LobbyState)
@warning_ignore("unused_signal")
signal lobby_updated(state: LobbyState)
@warning_ignore("unused_signal")
signal join_failed(code: StringName, message: String)
@warning_ignore("unused_signal")
signal match_started(state: LobbyState, local_role: RoleRules.Role)
@warning_ignore("unused_signal")
signal lobby_closed(reason: String)


@abstract func create_lobby(local_player_id: String, display_name: String) -> void
@abstract func join_lobby(local_player_id: String, lobby_code: String, display_name: String, host_ip: String = "") -> void
@abstract func select_color(color_id: StringName) -> void
@abstract func leave_lobby() -> void
@abstract func start_match() -> void


# Non-LAN transports leave this empty so the UI hides LAN IP instructions automatically.
func get_host_addresses() -> PackedStringArray:
	return PackedStringArray()


# Optional host-only notice (e.g. LAN auto-discovery unavailable); empty when none.
func get_host_notice() -> String:
	return ""


func is_host() -> bool:
	return false


# Returns the player id of an admitted peer, or "" for a peer the host never admitted.
func get_player_id(_peer_id: int) -> String:
	return ""


# Host only. Peers of admitted players that are still connected, without the host itself.
func get_admitted_peer_ids() -> Array[int]:
	return []


# Host only. Player ids that are still connected, including the host's own.
func get_connected_player_ids() -> Array[String]:
	return []
