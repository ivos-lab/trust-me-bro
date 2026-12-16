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
# The host decided the match is over; the reason is a LobbyRules.END_REASON_* code.
@warning_ignore("unused_signal")
signal match_ended(reason: StringName)


@abstract func create_lobby(local_player_id: StringName, display_name: String) -> void
@abstract func join_lobby(local_player_id: StringName, lobby_code: String, display_name: String, host_ip: String = "") -> void
@abstract func get_player_id(peer_id: int) -> StringName
@abstract func select_color(color_id: StringName) -> void
@abstract func leave_lobby() -> void
@abstract func start_match() -> void


# TEMP: debug-only hook each transport overrides to cut its own connection; remove with NetworkManager.debug_drop_connection.
func debug_drop_connection() -> void:
	pass


# Non-LAN transports leave this empty so the UI hides LAN IP instructions automatically.
func get_host_addresses() -> PackedStringArray:
	return PackedStringArray()


# Optional host-only notice (e.g. LAN auto-discovery unavailable); empty when none.
func get_host_notice() -> String:
	return ""


func is_host() -> bool:
	return false


# Returns admitted remote client peer IDs, or an empty array outside a host transport.
func get_admitted_peer_ids() -> Array[int]:
	return []


# Host-only loaded situation carrying secret factuality, or null on non-host transports.
func get_host_situation() -> SituationResource:
	return null
