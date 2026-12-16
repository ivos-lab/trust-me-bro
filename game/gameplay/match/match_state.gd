class_name MatchState

# Client-local match session state constructed from public LobbyState plus this phone's private role.
# Never serialize or broadcast this object over the network.

var lobby: LobbyState = null
var local_player_id: StringName = &""
var local_role := RoleRules.Role.NONE


func _init(
	lobby_state: LobbyState = null,
	player_id: StringName = &"",
	role: RoleRules.Role = RoleRules.Role.NONE
) -> void:
	lobby = lobby_state
	local_player_id = player_id
	local_role = role
