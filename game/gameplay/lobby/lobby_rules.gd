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
const ERR_INVALID_COLOR := &"INVALID_COLOR"
const ERR_COLOR_TAKEN := &"COLOR_TAKEN"
const ERR_PLAYER_NOT_FOUND := &"PLAYER_NOT_FOUND"
const ERR_INVALID_PLAYER: StringName = &"INVALID_PLAYER"

# How long a Reconnecting seat is held before it becomes Out. Placeholder value, expected to change.
const DROP_GRACE_SEC: float = 5.0
const END_REASON_PEDDLER_OUT: StringName = &"PEDDLER_OUT"

enum MatchOutcome {
	ONGOING,
	CITIZENS_WIN,
}

const MSG_LOBBY_NOT_FOUND: String = "Lobby not found"
# One message for every seat problem, so a refusal never says which player IDs exist or are connected.
const MSG_SEAT_UNAVAILABLE: String = "Seat not available"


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


static func create_lobby(host_id: StringName, host_name: String, rng: RandomNumberGenerator = null) -> LobbyState:
	var state: LobbyState = LobbyState.new()
	state.lobby_code = generate_lobby_code(rng)
	state.host_id = host_id
	var initial_color: StringName = pick_random_open_color(state, rng)
	state.players.append(PlayerInfo.new(host_id, host_name, true, initial_color))
	return state


static func get_available_colors(state: LobbyState) -> Array[StringName]:
	var taken: Dictionary[StringName, bool] = {}
	if state != null:
		for player: PlayerInfo in state.players:
			if not player.color_id.is_empty():
				taken[player.color_id] = true

	var available: Array[StringName] = []
	for color_id: StringName in CharacterColors.IDS:
		if not taken.has(color_id):
			available.append(color_id)
	return available


static func pick_random_open_color(state: LobbyState, rng: RandomNumberGenerator = null) -> StringName:
	var available: Array[StringName] = get_available_colors(state)
	if available.is_empty():
		return &""

	var generator: RandomNumberGenerator = rng
	if generator == null:
		generator = RandomNumberGenerator.new()
		generator.randomize()

	var idx: int = generator.randi_range(0, available.size() - 1)
	return available[idx]


static func change_player_color(
	state: LobbyState,
	player_id: StringName,
	color_id: StringName
) -> ValidationResult:
	if state == null:
		return ValidationResult.failure(ERR_LOBBY_NOT_FOUND, MSG_LOBBY_NOT_FOUND)
	if state.status != LobbyState.Status.LOBBY:
		return ValidationResult.failure(ERR_MATCH_IN_PROGRESS, "Match already in progress")
	if not CharacterColors.is_valid(color_id):
		return ValidationResult.failure(ERR_INVALID_COLOR, "Invalid character color")

	var player: PlayerInfo = state.find_player(player_id)
	if player == null:
		return ValidationResult.failure(ERR_PLAYER_NOT_FOUND, "Player not in lobby")
	if player.color_id == color_id:
		return ValidationResult.success(String(color_id))

	for other: PlayerInfo in state.players:
		if other.id != player_id and other.color_id == color_id:
			return ValidationResult.failure(ERR_COLOR_TAKEN, "Color already taken")

	player.color_id = color_id
	return ValidationResult.success(String(color_id))


## Checks that the submitted code belongs to this lobby.
## Returns a success result with the normalized code, or a failure result otherwise.
static func validate_code_matches(p_state: LobbyState, p_submitted_code: String) -> ValidationResult:
	if p_state == null:
		return ValidationResult.failure(ERR_INVALID_CODE, MSG_LOBBY_NOT_FOUND)

	var normalized_submitted: String = normalize_code(p_submitted_code)
	var normalized_expected: String = normalize_code(p_state.lobby_code)
	if normalized_submitted.is_empty() or normalized_submitted != normalized_expected:
		return ValidationResult.failure(ERR_INVALID_CODE, MSG_LOBBY_NOT_FOUND)

	return ValidationResult.success(normalized_submitted)


## Validates the player's join request against the current lobby state.
## Returns a validation result indicating success or failure.
static func validate_join(p_state: LobbyState, p_submitted_code: String, p_player_id: StringName) -> ValidationResult:
	var code_check: ValidationResult = validate_code_matches(p_state, p_submitted_code)
	if not code_check.ok:
		return code_check

	# If the lobby is already in match, reject the join request.
	if p_state.status != LobbyState.Status.LOBBY:
		return ValidationResult.failure(ERR_MATCH_IN_PROGRESS, "Match already in progress")

	# If the lobby is full, reject the join request.
	if p_state.players.size() >= p_state.max_players:
		return ValidationResult.failure(ERR_LOBBY_FULL, "Lobby full")

	# If the player ID is empty or already exists, reject the join request.
	var clean_id: String = p_player_id.strip_edges()
	if clean_id.is_empty() or p_state.has_player(StringName(clean_id)):
		return ValidationResult.failure(ERR_DUPLICATE_PLAYER, "Player already in lobby")

	return ValidationResult.success(clean_id)


## Validates the player's rejoin request.
## Returns a success result with the player ID if the code matches and the seat is Reconnecting, or a failure result otherwise.
static func validate_rejoin(p_state: LobbyState, p_submitted_code: String, p_player_id: StringName) -> ValidationResult:
	# The code is checked first so a wrong code learns nothing about which seats exist.
	var code_check: ValidationResult = validate_code_matches(p_state, p_submitted_code)
	if not code_check.ok:
		return code_check

	var player_info: PlayerInfo = p_state.find_player(p_player_id)
	if player_info == null:
		return ValidationResult.failure(ERR_INVALID_PLAYER, MSG_SEAT_UNAVAILABLE)

	if player_info.connection_state != PlayerInfo.ConnectionState.RECONNECTING:
		return ValidationResult.failure(ERR_INVALID_PLAYER, MSG_SEAT_UNAVAILABLE)

	return ValidationResult.success(p_player_id)


static func add_player(
	state: LobbyState,
	submitted_code: String,
	player_id: StringName,
	display_name: String,
	rng: RandomNumberGenerator = null
) -> ValidationResult:
	var name_check: ValidationResult = validate_display_name(display_name)
	if not name_check.ok:
		return name_check

	var join_check: ValidationResult = validate_join(state, submitted_code, player_id)
	if not join_check.ok:
		return join_check

	var initial_color: StringName = pick_random_open_color(state, rng)
	state.players.append(PlayerInfo.new(StringName(join_check.value), name_check.value, false, initial_color))
	return join_check


## Marks a connected player as Reconnecting when they lose connection.
## Returns true if the player became Reconnecting, false otherwise.
static func drop_player(
	p_state: LobbyState,
	p_player_id: StringName
) -> bool:
	if p_player_id.is_empty():
		return false

	var player_info: PlayerInfo = p_state.find_player(p_player_id)
	if player_info == null:
		return false

	if player_info.connection_state != PlayerInfo.ConnectionState.CONNECTED:
		return false

	player_info.change_connection_state(PlayerInfo.ConnectionState.RECONNECTING)
	return true


## Turns a Reconnecting seat into Out once its grace window has run out.
## Returns true only when the seat was Reconnecting; a seat that already rejoined or is already Out is left alone.
static func expire_drop(
	p_state: LobbyState,
	p_player_id: StringName
) -> bool:
	if p_state == null or p_player_id.is_empty():
		return false

	var player_info: PlayerInfo = p_state.find_player(p_player_id)
	if player_info == null:
		return false

	if player_info.connection_state != PlayerInfo.ConnectionState.RECONNECTING:
		return false

	player_info.change_connection_state(PlayerInfo.ConnectionState.OUT)
	return true


## Marks a player's seat Out immediately when they leave a running match on purpose.
## Returns true only when the seat transitions into Out; lobby state or already-Out seats return false.
static func leave_player(
	p_state: LobbyState,
	p_player_id: StringName
) -> bool:
	if p_state == null or p_state.status != LobbyState.Status.IN_MATCH or p_player_id.is_empty():
		return false

	var player_info: PlayerInfo = p_state.find_player(p_player_id)
	if player_info == null or player_info.connection_state == PlayerInfo.ConnectionState.OUT:
		return false

	player_info.change_connection_state(PlayerInfo.ConnectionState.OUT)
	return true


## Rejoins a player when their connection state is Reconnecting.
## Returns the validation result; the seat only becomes connected when it is ok.
static func rejoin_player(
	p_state: LobbyState,
	p_submitted_code: String,
	p_player_id: StringName
) -> ValidationResult:
	var rejoin_check: ValidationResult = validate_rejoin(p_state, p_submitted_code, p_player_id)
	if not rejoin_check.ok:
		return rejoin_check

	var player_info: PlayerInfo = p_state.find_player(StringName(rejoin_check.value))
	player_info.change_connection_state(PlayerInfo.ConnectionState.CONNECTED)
	return rejoin_check


static func can_start_match(state: LobbyState, requester_id: StringName) -> bool:
	if state == null:
		return false
	if requester_id.is_empty() or state.host_id != requester_id:
		return false
	if state.status != LobbyState.Status.LOBBY:
		return false

	var player_count: int = state.players.size()
	return player_count >= state.min_players and player_count <= state.max_players


static func start_match(state: LobbyState, requester_id: StringName) -> bool:
	if not can_start_match(state, requester_id):
		return false
	state.status = LobbyState.Status.IN_MATCH
	return true


## Says whether the match is over. Roles are secret, so the host passes in its own role table.
## Today only one thing ends a match: the Peddler's seat is Out. Vote results will join this check.
static func get_match_outcome(
	p_state: LobbyState,
	p_roles: Dictionary[StringName, RoleRules.Role]
) -> MatchOutcome:
	if p_state == null or p_state.status != LobbyState.Status.IN_MATCH:
		return MatchOutcome.ONGOING

	for player_id: StringName in p_roles.keys():
		if p_roles[player_id] != RoleRules.Role.PEDDLER:
			continue
		var peddler: PlayerInfo = p_state.find_player(player_id)
		if peddler != null and peddler.connection_state == PlayerInfo.ConnectionState.OUT:
			return MatchOutcome.CITIZENS_WIN
	return MatchOutcome.ONGOING


## The next host is the earliest seat in join order, other than the current host, that is still connected.
## Returns an empty id when nobody qualifies. Every phone computes this from its own copy of the state.
static func pick_next_host(p_state: LobbyState) -> StringName:
	if p_state == null:
		return &""

	for player: PlayerInfo in p_state.players:
		if player.id != p_state.host_id and player.connection_state == PlayerInfo.ConnectionState.CONNECTED:
			return player.id
	return &""


## Says whether the host is the only seat still Connected in a running match. A host that loses every client
## at once has lost its own network, so it gives up hosting. In the lobby a leaving player just frees a seat.
static func is_host_alone(p_state: LobbyState) -> bool:
	if p_state == null or p_state.status != LobbyState.Status.IN_MATCH:
		return false

	for player: PlayerInfo in p_state.players:
		if player.id != p_state.host_id and player.connection_state == PlayerInfo.ConnectionState.CONNECTED:
			return false
	return true


## Makes p_new_host_id the host of a running match. Every other seat that was connected becomes Reconnecting,
## because their phones still have to find the new host. Returns false when the seat cannot host.
static func take_over_host(p_state: LobbyState, p_new_host_id: StringName) -> bool:
	if p_state == null or p_state.status != LobbyState.Status.IN_MATCH:
		return false

	var new_host: PlayerInfo = p_state.find_player(p_new_host_id)
	if new_host == null or new_host.connection_state != PlayerInfo.ConnectionState.CONNECTED:
		return false

	p_state.host_id = p_new_host_id
	for player: PlayerInfo in p_state.players:
		player.is_host = player.id == p_new_host_id
		if player.id != p_new_host_id and player.connection_state == PlayerInfo.ConnectionState.CONNECTED:
			player.change_connection_state(PlayerInfo.ConnectionState.RECONNECTING)
	return true
