class_name LobbyRules
extends RefCounted

# Excludes visually ambiguous characters (0, O, 1, I, L) for verbal/phone sharing.
const CODE_ALPHABET: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 5
const MAX_DISPLAY_NAME_LENGTH: int = 16

const ERR_EMPTY_NAME: StringName = &"EMPTY_NAME"
const ERR_NAME_TOO_LONG: StringName = &"NAME_TOO_LONG"
const ERR_INVALID_CODE: StringName = &"INVALID_CODE"
const ERR_LOBBY_NOT_FOUND: StringName = &"LOBBY_NOT_FOUND"
const ERR_MATCH_IN_PROGRESS: StringName = &"MATCH_IN_PROGRESS"
const ERR_LOBBY_FULL: StringName = &"LOBBY_FULL"
const ERR_DUPLICATE_PLAYER: StringName = &"DUPLICATE_PLAYER"

const MSG_LOBBY_NOT_FOUND: String = "Lobby not found"


class ValidationResult:
	var ok: bool = false
	var value: String = ""
	var code: StringName = &""
	var message: String = ""

	static func success(p_value: String = "") -> ValidationResult:
		var result: ValidationResult = ValidationResult.new()
		result.ok = true
		result.value = p_value
		return result

	static func failure(p_code: StringName, p_message: String) -> ValidationResult:
		var result: ValidationResult = ValidationResult.new()
		result.code = p_code
		result.message = p_message
		return result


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


static func validate_lobby_code(raw: String) -> ValidationResult:
	var code: String = normalize_code(raw)
	if code.is_empty():
		return ValidationResult.failure(ERR_INVALID_CODE, "Please enter a lobby code")
	return ValidationResult.success(code)


static func validate_display_name(raw: String) -> ValidationResult:
	var trimmed: String = normalize_display_name(raw)
	if trimmed.is_empty():
		return ValidationResult.failure(ERR_EMPTY_NAME, "Please enter a display name")
	if trimmed.length() > MAX_DISPLAY_NAME_LENGTH:
		return ValidationResult.failure(
			ERR_NAME_TOO_LONG,
			"Display name must be %d characters or fewer" % MAX_DISPLAY_NAME_LENGTH
		)
	return ValidationResult.success(trimmed)


static func create_lobby(host_id: String, host_name: String, rng: RandomNumberGenerator = null) -> LobbyState:
	var state: LobbyState = LobbyState.new()
	state.lobby_code = generate_lobby_code(rng)
	state.host_id = host_id
	state.players.append(PlayerInfo.new(host_id, host_name, true))
	return state


static func validate_join(state: LobbyState, submitted_code: String, player_id: String) -> ValidationResult:
	if state == null:
		return ValidationResult.failure(ERR_INVALID_CODE, MSG_LOBBY_NOT_FOUND)

	var normalized_submitted: String = normalize_code(submitted_code)
	var normalized_expected: String = normalize_code(state.lobby_code)
	if normalized_submitted.is_empty() or normalized_submitted != normalized_expected:
		return ValidationResult.failure(ERR_INVALID_CODE, MSG_LOBBY_NOT_FOUND)
	if state.status != LobbyState.Status.LOBBY:
		return ValidationResult.failure(ERR_MATCH_IN_PROGRESS, "Match already in progress")
	if state.players.size() >= state.max_players:
		return ValidationResult.failure(ERR_LOBBY_FULL, "Lobby full")

	var clean_id: String = player_id.strip_edges()
	if clean_id.is_empty() or state.has_player(clean_id):
		return ValidationResult.failure(ERR_DUPLICATE_PLAYER, "Player already in lobby")

	return ValidationResult.success(clean_id)


static func add_player(
	state: LobbyState,
	submitted_code: String,
	player_id: String,
	display_name: String
) -> ValidationResult:
	var name_check: ValidationResult = validate_display_name(display_name)
	if not name_check.ok:
		return name_check

	var join_check: ValidationResult = validate_join(state, submitted_code, player_id)
	if not join_check.ok:
		return join_check

	state.players.append(PlayerInfo.new(join_check.value, name_check.value, false))
	return join_check


static func can_start_match(state: LobbyState, requester_id: String) -> bool:
	if state == null:
		return false
	if requester_id.is_empty() or state.host_id != requester_id:
		return false
	if state.status != LobbyState.Status.LOBBY:
		return false

	var player_count: int = state.players.size()
	return player_count >= state.min_players and player_count <= state.max_players


static func start_match(state: LobbyState, requester_id: String) -> bool:
	if not can_start_match(state, requester_id):
		return false
	state.status = LobbyState.Status.IN_MATCH
	return true
