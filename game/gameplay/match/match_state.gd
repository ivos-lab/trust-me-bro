class_name MatchState

# Client-local match session state constructed from public LobbyState plus this phone's private role.
# Never serialize or broadcast this object over the network.

var lobby: LobbyState = null
var local_player_id := ""
var local_role := RoleRules.Role.NONE
# Public. Only timer.to_dict() ever crosses the network, never this object.
var timer: MatchTimerState = null


func _init(
	p_lobby: LobbyState = null,
	p_local_player_id: String = "",
	p_local_role: RoleRules.Role = RoleRules.Role.NONE
) -> void:
	lobby = p_lobby
	local_player_id = p_local_player_id
	local_role = p_local_role
