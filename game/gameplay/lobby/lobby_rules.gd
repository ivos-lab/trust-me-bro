class_name LobbyRules

## Pure lobby, seat, rejoin, and host-handover rules with no node or network dependencies.

enum MatchOutcome {
	ONGOING,
	CITIZENS_WIN,
}

# Excludes visually ambiguous characters (0, O, 1, I, L) for verbal/phone sharing.
const CODE_ALPHABET := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_LENGTH := 5
const MAX_DISPLAY_NAME_LENGTH := 16
# First duplicate gets " (2)" because the original player is implicitly #1.
const FIRST_DUPLICATE_SUFFIX := 2

const ERR_EMPTY_NAME := &"EMPTY_NAME"
const ERR_NAME_TOO_LONG := &"NAME_TOO_LONG"
const ERR_INVALID_NAME := &"INVALID_NAME"
const ERR_INVALID_CODE := &"INVALID_CODE"
const ERR_LOBBY_NOT_FOUND := &"LOBBY_NOT_FOUND"
const ERR_MATCH_IN_PROGRESS := &"MATCH_IN_PROGRESS"
const ERR_LOBBY_FULL := &"LOBBY_FULL"
const ERR_DUPLICATE_PLAYER := &"DUPLICATE_PLAYER"
const ERR_INVALID_COLOR := &"INVALID_COLOR"
const ERR_COLOR_TAKEN := &"COLOR_TAKEN"
const ERR_PLAYER_NOT_FOUND := &"PLAYER_NOT_FOUND"
const ERR_INVALID_PLAYER := &"INVALID_PLAYER"

# TEMP: placeholder reconnect grace window; replace with value tuned on phones.
const DROP_GRACE_SEC := 5.0
const END_REASON_PEDDLER_OUT := &"PEDDLER_OUT"
const END_REASON_TIME_UP := &"TIME_UP"

const MSG_LOBBY_NOT_FOUND := "Lobby not found"
# One message for every seat problem, so refusals never reveal which IDs exist or are connected.
const MSG_SEAT_UNAVAILABLE := "Seat not available"

# Matches two or more consecutive spaces so display names collapse cleanly.
const MULTI_SPACE_PATTERN := " {2,}"
# Uses PCRE2 \A/\z anchors and \p{L} with at most one combining mark (\p{Mn}?) so composed
# and decomposed Unicode letters (e.g. Peña / Pen\u0303a) pass while stacked Zalgo marks,
# control chars, emojis, and symbols fail.
const ALLOWED_NAME_PATTERN := "\\A(?:[\\p{L}]\\p{Mn}?|[0-9 _\\-\\.'])+\\z"
# Ensures a name contains at least one readable letter or digit, not punctuation alone.
const LETTER_OR_DIGIT_PATTERN := "[\\p{L}0-9]"
# Mobile keyboards often insert curly apostrophes instead of straight ASCII ones.
const RIGHT_CURLY_APOSTROPHE := "\u2019"
const LEFT_CURLY_APOSTROPHE := "\u2018"
const STRAIGHT_APOSTROPHE := "'"

static var _multi_space_regex: RegEx
static var _allowed_name_regex: RegEx
static var _letter_or_digit_regex: RegEx


static func _static_init() -> void:
	_multi_space_regex = _compile_regex(MULTI_SPACE_PATTERN)
	_allowed_name_regex = _compile_regex(ALLOWED_NAME_PATTERN)
	_letter_or_digit_regex = _compile_regex(LETTER_OR_DIGIT_PATTERN)


static func generate_lobby_code(rng: RandomNumberGenerator = null) -> String:
	var generator: RandomNumberGenerator = rng
	if generator == null:
		generator = RandomNumberGenerator.new()
		generator.randomize()

	var code := ""
	var alphabet_size: int = CODE_ALPHABET.length()
	for i: int in range(CODE_LENGTH):
		var idx: int = generator.randi_range(0, alphabet_size - 1)
		code += CODE_ALPHABET.substr(idx, 1)

	return code


static func normalize_code(raw: String) -> String:
	return raw.strip_edges().to_upper()


static func normalize_display_name(raw: String) -> String:
	var trimmed := (
		raw
		. replace(RIGHT_CURLY_APOSTROPHE, STRAIGHT_APOSTROPHE)
		. replace(LEFT_CURLY_APOSTROPHE, STRAIGHT_APOSTROPHE)
		. strip_edges()
	)
	return _multi_space_regex.sub(trimmed, " ", true)


static func validate_lobby_code(raw: String) -> ValidationResult:
	var code: String = normalize_code(raw)
	if code.is_empty():
		return ValidationResult.failure(ERR_INVALID_CODE, "Please enter a lobby code")
	return ValidationResult.success(code)


static func validate_display_name(raw: String) -> ValidationResult:
	var normalized := normalize_display_name(raw)
	if normalized.is_empty():
		return ValidationResult.failure(ERR_EMPTY_NAME, "Please enter a display name")
	if normalized.length() > MAX_DISPLAY_NAME_LENGTH:
		return ValidationResult.failure(
			ERR_NAME_TOO_LONG,
			"Display name must be %d characters or fewer" % MAX_DISPLAY_NAME_LENGTH
		)
	if _allowed_name_regex.search(normalized) == null:
		return ValidationResult.failure(
			ERR_INVALID_NAME, "Use only letters, numbers, spaces, or _ - . '"
		)
	if _letter_or_digit_regex.search(normalized) == null:
		return ValidationResult.failure(ERR_INVALID_NAME, "Include at least one letter or number")
	return ValidationResult.success(normalized)


## Returns normalized display_name if unused in state, or appends " (2)", " (3)", ...
## (case-insensitive check) while staying within MAX_DISPLAY_NAME_LENGTH.
static func resolve_unique_display_name(state: LobbyState, display_name: String) -> String:
	var base_name: String = normalize_display_name(display_name)
	if state == null:
		return base_name

	var taken: Dictionary[String, bool] = {}
	# shortcut: to_lower() does not fold NFC/NFD Unicode; upgrade if cross-OS duplicates appear.
	for player: PlayerInfo in state.players:
		taken[player.display_name.to_lower()] = true

	var suffix := FIRST_DUPLICATE_SUFFIX
	var candidate := base_name
	while taken.has(candidate.to_lower()):
		var suffix_text := " (%d)" % suffix
		var max_base_length: int = maxi(0, MAX_DISPLAY_NAME_LENGTH - suffix_text.length())
		var trimmed_base := base_name.substr(0, max_base_length).strip_edges()
		candidate = trimmed_base + suffix_text
		suffix += 1
	return candidate


static func create_lobby(
	host_id: StringName, host_name: String, rng: RandomNumberGenerator = null
) -> LobbyState:
	var state := LobbyState.new()
	state.lobby_code = generate_lobby_code(rng)
	state.host_id = host_id
	var initial_color: StringName = pick_random_open_color(state, rng)
	state.players.append(
		PlayerInfo.new(
			host_id, host_name, true, initial_color, PlayerInfo.ConnectionState.CONNECTED, true
		)
	)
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


static func pick_random_open_color(
	state: LobbyState, rng: RandomNumberGenerator = null
) -> StringName:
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
	state: LobbyState, player_id: StringName, color_id: StringName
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
static func validate_code_matches(state: LobbyState, submitted_code: String) -> ValidationResult:
	if state == null:
		return ValidationResult.failure(ERR_INVALID_CODE, MSG_LOBBY_NOT_FOUND)

	var normalized_submitted: String = normalize_code(submitted_code)
	var normalized_expected: String = normalize_code(state.lobby_code)
	if normalized_submitted.is_empty() or normalized_submitted != normalized_expected:
		return ValidationResult.failure(ERR_INVALID_CODE, MSG_LOBBY_NOT_FOUND)

	return ValidationResult.success(normalized_submitted)


## Validates the player's join request against the current lobby state.
## Returns a validation result indicating success or failure.
static func validate_join(
	state: LobbyState, submitted_code: String, player_id: StringName
) -> ValidationResult:
	var code_check: ValidationResult = validate_code_matches(state, submitted_code)
	if not code_check.ok:
		return code_check

	# If the lobby is already in match, reject the join request.
	if state.status != LobbyState.Status.LOBBY:
		return ValidationResult.failure(ERR_MATCH_IN_PROGRESS, "Match already in progress")

	# If the lobby is full, reject the join request.
	if state.players.size() >= state.max_players:
		return ValidationResult.failure(ERR_LOBBY_FULL, "Lobby full")

	# If the player ID is empty or already exists, reject the join request.
	var clean_id: String = player_id.strip_edges()
	if clean_id.is_empty() or state.has_player(StringName(clean_id)):
		return ValidationResult.failure(ERR_DUPLICATE_PLAYER, "Player already in lobby")

	return ValidationResult.success(clean_id)


## Validates the player's rejoin request.
## Returns success with the player ID if the code matches and the seat is Reconnecting.
static func validate_rejoin(
	state: LobbyState, submitted_code: String, player_id: StringName
) -> ValidationResult:
	# The code is checked first so a wrong code learns nothing about which seats exist.
	var code_check: ValidationResult = validate_code_matches(state, submitted_code)
	if not code_check.ok:
		return code_check

	var player_info: PlayerInfo = state.find_player(player_id)
	if player_info == null:
		return ValidationResult.failure(ERR_INVALID_PLAYER, MSG_SEAT_UNAVAILABLE)

	if player_info.connection_state != PlayerInfo.ConnectionState.RECONNECTING:
		return ValidationResult.failure(ERR_INVALID_PLAYER, MSG_SEAT_UNAVAILABLE)

	return ValidationResult.success(player_id)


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

	var unique_name: String = resolve_unique_display_name(state, name_check.value)
	var initial_color: StringName = pick_random_open_color(state, rng)
	state.players.append(
		PlayerInfo.new(StringName(join_check.value), unique_name, false, initial_color)
	)
	return join_check


## Marks a connected player as Reconnecting when they lose connection.
## Returns true if the player became Reconnecting, false otherwise.
static func drop_player(state: LobbyState, player_id: StringName) -> bool:
	if state == null or player_id.is_empty():
		return false

	var player_info: PlayerInfo = state.find_player(player_id)
	if player_info == null:
		return false

	if player_info.connection_state != PlayerInfo.ConnectionState.CONNECTED:
		return false

	player_info.change_connection_state(PlayerInfo.ConnectionState.RECONNECTING)
	return true


## Turns a Reconnecting seat into Out once its grace window has run out.
## Returns true only when the seat was Reconnecting; already-rejoined or Out seats are untouched.
static func expire_drop(state: LobbyState, player_id: StringName) -> bool:
	if state == null or player_id.is_empty():
		return false

	var player_info: PlayerInfo = state.find_player(player_id)
	if player_info == null:
		return false

	if player_info.connection_state != PlayerInfo.ConnectionState.RECONNECTING:
		return false

	player_info.change_connection_state(PlayerInfo.ConnectionState.OUT)
	return true


## Marks a player's seat Out immediately when they leave a running match on purpose.
## Returns true only on a transition into Out; lobby or already-Out seats return false.
static func leave_player(state: LobbyState, player_id: StringName) -> bool:
	if state == null or state.status != LobbyState.Status.IN_MATCH or player_id.is_empty():
		return false

	var player_info: PlayerInfo = state.find_player(player_id)
	if player_info == null or player_info.connection_state == PlayerInfo.ConnectionState.OUT:
		return false

	player_info.change_connection_state(PlayerInfo.ConnectionState.OUT)
	return true


## Rejoins a player when their connection state is Reconnecting.
## Returns the validation result; the seat only becomes connected when it is ok.
static func rejoin_player(
	state: LobbyState, submitted_code: String, player_id: StringName
) -> ValidationResult:
	var rejoin_check: ValidationResult = validate_rejoin(state, submitted_code, player_id)
	if not rejoin_check.ok:
		return rejoin_check

	var player_info: PlayerInfo = state.find_player(StringName(rejoin_check.value))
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
	state: LobbyState, roles: Dictionary[StringName, RoleRules.Role]
) -> MatchOutcome:
	if state == null or state.status != LobbyState.Status.IN_MATCH:
		return MatchOutcome.ONGOING

	for player_id: StringName in roles.keys():
		if roles[player_id] != RoleRules.Role.PEDDLER:
			continue
		var peddler: PlayerInfo = state.find_player(player_id)
		if peddler != null and peddler.connection_state == PlayerInfo.ConnectionState.OUT:
			return MatchOutcome.CITIZENS_WIN
	return MatchOutcome.ONGOING


## The next host is the earliest connected non-host seat in join order that has not hosted yet;
## if everyone connected has already hosted, it falls back to the earliest connected former host.
## Returns an empty ID when nobody qualifies. Every phone computes this from its own state copy.
static func pick_next_host(state: LobbyState) -> StringName:
	if state == null:
		return &""

	var fallback_id := &""
	for player: PlayerInfo in state.players:
		if (
			player.id == state.host_id
			or player.connection_state != PlayerInfo.ConnectionState.CONNECTED
		):
			continue
		if not player.has_hosted:
			return player.id
		if fallback_id.is_empty():
			fallback_id = player.id
	return fallback_id


## Says whether the host is the only seat still Connected in a running match.
static func is_host_alone(state: LobbyState) -> bool:
	if state == null or state.status != LobbyState.Status.IN_MATCH:
		return false

	for player: PlayerInfo in state.players:
		if (
			player.id != state.host_id
			and player.connection_state == PlayerInfo.ConnectionState.CONNECTED
		):
			return false
	return true


## Says whether the host should step down after losing clients.
## True only when the host is alone and at least two clients dropped together.
static func should_step_down(state: LobbyState, recent_drop_count: int) -> bool:
	return is_host_alone(state) and recent_drop_count >= 2


## Makes new_host_id the host of a running match. Every other connected seat becomes Reconnecting,
## because their phones still have to find the new host. Returns false when the seat cannot host.
static func take_over_host(state: LobbyState, new_host_id: StringName) -> bool:
	if state == null or state.status != LobbyState.Status.IN_MATCH:
		return false

	var new_host: PlayerInfo = state.find_player(new_host_id)
	if new_host == null or new_host.connection_state != PlayerInfo.ConnectionState.CONNECTED:
		return false

	state.host_id = new_host_id
	for player: PlayerInfo in state.players:
		player.is_host = player.id == new_host_id
		if player.id == new_host_id:
			player.has_hosted = true
			player.is_handing_over = false
		elif player.connection_state == PlayerInfo.ConnectionState.CONNECTED:
			player.change_connection_state(PlayerInfo.ConnectionState.RECONNECTING, true)
	return true


static func _compile_regex(pattern: String) -> RegEx:
	var regex := RegEx.new()
	if regex.compile(pattern) != OK:
		push_error("LobbyRules: failed to compile regex pattern: %s" % pattern)
	return regex


class ValidationResult:
	var ok := false
	var value := ""
	var code := &""
	var message := ""

	static func success(result_value: String = "") -> ValidationResult:
		var result := ValidationResult.new()
		result.ok = true
		result.value = result_value
		return result

	static func failure(error_code: StringName, error_message: String) -> ValidationResult:
		var result := ValidationResult.new()
		result.code = error_code
		result.message = error_message
		return result
