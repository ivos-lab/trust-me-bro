class_name LobbyRules
extends RefCounted

const CODE_ALPHABET: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 5
const MAX_DISPLAY_NAME_LENGTH: int = 16
const DEFAULT_MIN_PLAYERS: int = 4
const DEFAULT_MAX_PLAYERS: int = 6

const ERR_EMPTY_NAME: String = "EMPTY_NAME"
const ERR_NAME_TOO_LONG: String = "NAME_TOO_LONG"
const ERR_INVALID_CODE: String = "INVALID_CODE"
const ERR_LOBBY_NOT_FOUND: String = "LOBBY_NOT_FOUND"
const ERR_MATCH_IN_PROGRESS: String = "MATCH_IN_PROGRESS"
const ERR_LOBBY_FULL: String = "LOBBY_FULL"


static func generate_lobby_code(rng: RandomNumberGenerator = null) -> String:
	var generator: RandomNumberGenerator = rng
	if generator == null:
		generator = RandomNumberGenerator.new()
		generator.randomize()
	var code: String = ""
	var alphabet_size: int = CODE_ALPHABET.length()
	for i: int in range(CODE_LENGTH):
		var idx: int = generator.randi_range(0, alphabet_size - 1)
		code += CODE_ALPHABET.substr(idx, 1)
	return code


static func normalize_code(raw: String) -> String:
	return raw.strip_edges().to_upper()


static func normalize_display_name(raw: String) -> String:
	return raw.strip_edges()


static func validate_display_name(raw: String) -> Dictionary:
	var trimmed: String = normalize_display_name(raw)
	if trimmed.is_empty():
		return {
			"ok": false,
			"value": "",
			"code": ERR_EMPTY_NAME,
			"message": "Please enter a display name",
		}
	if trimmed.length() > MAX_DISPLAY_NAME_LENGTH:
		return {
			"ok": false,
			"value": trimmed,
			"code": ERR_NAME_TOO_LONG,
			"message": "Display name must be %d characters or fewer" % MAX_DISPLAY_NAME_LENGTH,
		}
	return {
		"ok": true,
		"value": trimmed,
		"code": "",
		"message": "",
	}


static func validate_join(state: LobbyState, submitted_code: String) -> Dictionary:
	if state == null:
		return {
			"ok": false,
			"code": ERR_INVALID_CODE,
			"message": "Lobby not found",
		}
	var normalized_submitted: String = normalize_code(submitted_code)
	var normalized_expected: String = normalize_code(state.lobby_code)
	if normalized_submitted.is_empty() or normalized_submitted != normalized_expected:
		return {
			"ok": false,
			"code": ERR_INVALID_CODE,
			"message": "Lobby not found",
		}
	if state.status != LobbyState.Status.LOBBY:
		return {
			"ok": false,
			"code": ERR_MATCH_IN_PROGRESS,
			"message": "Match already in progress",
		}
	if state.players.size() >= state.max_players:
		return {
			"ok": false,
			"code": ERR_LOBBY_FULL,
			"message": "Lobby full",
		}
	return {
		"ok": true,
		"code": "",
		"message": "",
	}


static func can_start_match(state: LobbyState, requester_id: String) -> bool:
	if state == null:
		return false
	if requester_id.is_empty() or state.host_id != requester_id:
		return false
	if state.status != LobbyState.Status.LOBBY:
		return false
	var player_count: int = state.players.size()
	return player_count >= state.min_players and player_count <= state.max_players
