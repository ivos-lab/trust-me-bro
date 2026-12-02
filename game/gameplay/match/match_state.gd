class_name MatchState

# Client-local match session state constructed from public LobbyState plus this phone's private role.
# Never serialize or broadcast this object over the network.

var lobby: LobbyState = null
var local_player_id := ""
var local_role: RoleRules.Role = RoleRules.Role.NONE


func _init(
	p_lobby: LobbyState = null,
	p_local_player_id: String = "",
	p_local_role: RoleRules.Role = RoleRules.Role.NONE
) -> void:
	lobby = p_lobby
	local_player_id = p_local_player_id
	local_role = p_local_role


func is_peddler() -> bool:
	return local_role == RoleRules.Role.PEDDLER


func get_local_player() -> PlayerInfo:
	if lobby == null:
		return null
	return lobby.find_player(local_player_id)
