class_name LobbyRules
extends RefCounted

# Excludes visually ambiguous characters (0, O, 1, I, L) for verbal/phone sharing.
const CODE_ALPHABET: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const CODE_LENGTH: int = 5
const MAX_DISPLAY_NAME_LENGTH: int = 16

const ERR_EMPTY_NAME: StringName = &"EMPTY_NAME"
const ERR_NAME_TOO_LONG: StringName = &"NAME_TOO_LONG"
const ERR_INVALID_NAME := &"INVALID_NAME"
const ERR_INVALID_CODE: StringName = &"INVALID_CODE"
const ERR_LOBBY_NOT_FOUND: StringName = &"LOBBY_NOT_FOUND"
const ERR_MATCH_IN_PROGRESS: StringName = &"MATCH_IN_PROGRESS"
const ERR_LOBBY_FULL: StringName = &"LOBBY_FULL"
const ERR_DUPLICATE_PLAYER: StringName = &"DUPLICATE_PLAYER"
const ERR_INVALID_COLOR := &"INVALID_COLOR"
const ERR_COLOR_TAKEN := &"COLOR_TAKEN"
const ERR_PLAYER_NOT_FOUND := &"PLAYER_NOT_FOUND"

const MSG_LOBBY_NOT_FOUND: String = "Lobby not found"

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


static func _static_init() -> void:
	_multi_space_regex = _compile_regex(MULTI_SPACE_PATTERN)
	_allowed_name_regex = _compile_regex(ALLOWED_NAME_PATTERN)
	_letter_or_digit_regex = _compile_regex(LETTER_OR_DIGIT_PATTERN)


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
	var trimmed := (
		raw
		.replace(RIGHT_CURLY_APOSTROPHE, STRAIGHT_APOSTROPHE)
		.replace(LEFT_CURLY_APOSTROPHE, STRAIGHT_APOSTROPHE)
		.strip_edges()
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
			ERR_INVALID_NAME,
			"Use only letters, numbers, spaces, or _ - . '"
		)
	if _letter_or_digit_regex.search(normalized) == null:
		return ValidationResult.failure(
			ERR_INVALID_NAME,
			"Include at least one letter or number"
		)
	return ValidationResult.success(normalized)


static func create_lobby(host_id: String, host_name: String, rng: RandomNumberGenerator = null) -> LobbyState:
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
	player_id: String,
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
	state.players.append(PlayerInfo.new(join_check.value, name_check.value, false, initial_color))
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


static func _compile_regex(pattern: String) -> RegEx:
	var regex := RegEx.new()
	if regex.compile(pattern) != OK:
		push_error("LobbyRules: failed to compile regex pattern: %s" % pattern)
	return regex
