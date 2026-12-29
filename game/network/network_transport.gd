@abstract class_name NetworkTransport
extends Node

## Base transport contract implemented by LanTransport and future SpacetimeTransport.

# Emitted by concrete transport subclasses (LanTransport, future SpacetimeTransport).
@warning_ignore("unused_signal")
signal lobby_created(state: LobbyState)
@warning_ignore("unused_signal")
signal lobby_joined(state: LobbyState)
@warning_ignore("unused_signal")
signal lobby_updated(state: LobbyState)
@warning_ignore("unused_signal")
signal join_failed(message: String)
@warning_ignore("unused_signal")
signal match_started(state: LobbyState, local_role: RoleRules.Role)
@warning_ignore("unused_signal")
signal lobby_closed(reason: String)
# The host decided the match is over; the reason is a LobbyRules.END_REASON_* code.
@warning_ignore("unused_signal")
signal match_ended(reason: StringName)
@warning_ignore("unused_signal")
signal character_moved(player_id: StringName, position: Vector2)
# This phone took over as host after a host handover; the match goes on under it.
@warning_ignore("unused_signal")
signal became_host
# Host only. This phone is about to hand the match over; systems send the next host their last
# changes now. The next host is already picked, and it hears about the handover after this.
@warning_ignore("unused_signal")
signal handover_starting

@abstract func create_lobby(local_player_id: StringName, display_name: String) -> void
@abstract
func join_lobby(local_player_id: StringName, lobby_code: String, display_name: String) -> void
@abstract func get_player_id(peer_id: int) -> StringName
# Returns null for a player who is not in this lobby.
@abstract func get_player(player_id: StringName) -> PlayerInfo
@abstract func select_color(color_id: StringName) -> void
@abstract func send_character_position(position: Vector2) -> void
@abstract func leave_lobby() -> void
@abstract func start_match() -> void
# Host only. Ends the match for every phone; reason is a LobbyRules.END_REASON_* code.
@abstract func end_match(reason: StringName) -> void


# TEMP: debug-only hook to cut the connection; remove with NetworkManager.debug_drop_connection.
func debug_drop_connection() -> void:
	pass


func is_host() -> bool:
	return false


# Returns admitted remote client peer IDs, or an empty array outside a host transport.
func get_admitted_peer_ids() -> Array[int]:
	return []


# Host-only loaded situation carrying secret factuality, or null on non-host transports.
func get_host_situation() -> SituationResource:
	return null


# Host-only secret role of a player, or NONE on non-host transports.
func get_player_role(_player_id: StringName) -> RoleRules.Role:
	return RoleRules.Role.NONE


# Host-only peer that holds the role backup and takes over next, or 0 while no phone does.
func get_next_host_peer_id() -> int:
	return 0
