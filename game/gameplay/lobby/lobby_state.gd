class_name LobbyState
extends RefCounted

enum Status {
	LOBBY,
	IN_MATCH,
}

const DEFAULT_MIN_PLAYERS: int = 4
const DEFAULT_MAX_PLAYERS: int = 6

var lobby_code: String = ""
var status: Status = Status.LOBBY
var host_id: StringName = &""
var players: Array[PlayerInfo] = []
var min_players: int = DEFAULT_MIN_PLAYERS
var max_players: int = DEFAULT_MAX_PLAYERS


func find_player(player_id: StringName) -> PlayerInfo:
	for player: PlayerInfo in players:
		if player.id == player_id:
			return player
	return null


func has_player(player_id: StringName) -> bool:
	return find_player(player_id) != null


func remove_player(player_id: StringName) -> bool:
	for i: int in range(players.size()):
		if players[i].id == player_id:
			players.remove_at(i)
			return true
	return false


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
	state.status = (
		Status.IN_MATCH if int(data.get("status", 0)) == int(Status.IN_MATCH) else Status.LOBBY
	)
	state.host_id = StringName(str(data.get("host_id", "")))
	state.min_players = int(data.get("min_players", DEFAULT_MIN_PLAYERS))
	state.max_players = int(data.get("max_players", DEFAULT_MAX_PLAYERS))

	var raw_players: Variant = data.get("players", [])
	if raw_players is Array:
		for item: Variant in raw_players:
			if item is Dictionary:
				state.players.append(PlayerInfo.from_dict(item))

	return state
