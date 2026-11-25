class_name LobbyState
extends RefCounted

enum Status {
	LOBBY,
	IN_MATCH,
}

var lobby_code: String = ""
var status: Status = Status.LOBBY
var host_id: String = ""
var players: Array[PlayerInfo] = []
var min_players: int = 4
var max_players: int = 6


func find_player(player_id: String) -> PlayerInfo:
	for player: PlayerInfo in players:
		if player.id == player_id:
			return player
	return null


func has_player(player_id: String) -> bool:
	return find_player(player_id) != null


func to_dict() -> Dictionary:
	var serialized_players: Array[Dictionary] = []
	for player: PlayerInfo in players:
		serialized_players.append(player.to_dict())
	return {
		"lobby_code": lobby_code,
		"status": int(status),
		"host_id": host_id,
		"players": serialized_players,
		"min_players": min_players,
		"max_players": max_players,
	}


func duplicate_state() -> LobbyState:
	return LobbyState.from_dict(to_dict())


static func from_dict(data: Dictionary) -> LobbyState:
	var state: LobbyState = LobbyState.new()
	state.lobby_code = str(data.get("lobby_code", ""))
	state.status = Status.IN_MATCH if int(data.get("status", 0)) == int(Status.IN_MATCH) else Status.LOBBY
	state.host_id = str(data.get("host_id", ""))
	state.min_players = int(data.get("min_players", 4))
	state.max_players = int(data.get("max_players", 6))

	var raw_players: Variant = data.get("players", [])
	if raw_players is Array:
		for item: Variant in raw_players:
			if item is Dictionary:
				state.players.append(PlayerInfo.from_dict(item as Dictionary))
	return state
