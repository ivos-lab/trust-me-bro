extends GdUnitTestSuite

## Tests for LobbyRules code generation, display-name checks, and lobby limits.

const HOST_ID := &"host"
const HOST_NAME := "Host"
const LATE_PLAYER_ID := &"late_player"
const LATE_PLAYER_NAME := "Late Player"
const PLAYER_ID_FORMAT := "player_%d"
const PLAYER_NAME_FORMAT := "Player %d"
const FIXED_SEED := 42
const MAX_FUZZED_SEED := 1_000_000
# GdUnit4 defaults to 1000 iterations; 100 keeps each fuzzed test near 100 ms.
const FUZZER_ITERATIONS := 100


func test_generate_lobby_code_same_seed_returns_same_code() -> void:
	var first_rng: RandomNumberGenerator = _create_seeded_rng()
	var second_rng: RandomNumberGenerator = _create_seeded_rng()

	var first_code: String = LobbyRules.generate_lobby_code(first_rng)
	var second_code: String = LobbyRules.generate_lobby_code(second_rng)

	assert_str(first_code).is_equal(second_code)


func test_generate_lobby_code_any_seed_returns_code_length(
	fuzzer := Fuzzers.rangei(0, MAX_FUZZED_SEED),
	_fuzzer_iterations := FUZZER_ITERATIONS,
	_fuzzer_seed := FIXED_SEED
) -> void:
	var rng: RandomNumberGenerator = _create_seeded_rng(fuzzer.next_value())

	var code: String = LobbyRules.generate_lobby_code(rng)

	assert_int(code.length()).is_equal(LobbyRules.CODE_LENGTH)


func test_generate_lobby_code_any_seed_uses_only_code_alphabet(
	fuzzer := Fuzzers.rangei(0, MAX_FUZZED_SEED),
	_fuzzer_iterations := FUZZER_ITERATIONS,
	_fuzzer_seed := FIXED_SEED
) -> void:
	var rng: RandomNumberGenerator = _create_seeded_rng(fuzzer.next_value())

	var code: String = LobbyRules.generate_lobby_code(rng)

	for character: String in code:
		assert_str(LobbyRules.CODE_ALPHABET).contains(character)


func test_validate_display_name_empty_or_whitespace_fails_with_empty_name(
	case_name: String,
	raw_name: String,
	_test_parameters := [
		["empty string", ""],
		["spaces only", "   "],
		["tabs and newlines only", "\t\n  "],
	]
) -> void:
	var result := LobbyRules.validate_display_name(raw_name)

	assert_bool(result.ok).append_failure_message(case_name).is_false()
	assert_str(result.code).append_failure_message(case_name).is_equal(LobbyRules.ERR_EMPTY_NAME)
	assert_str(result.message).append_failure_message(case_name).is_equal(
		"Please enter a display name"
	)


func test_normalize_display_name_trims_edges() -> void:
	var normalized := LobbyRules.normalize_display_name("  Juan  ")

	assert_str(normalized).is_equal("Juan")


func test_normalize_display_name_collapses_repeated_spaces() -> void:
	var normalized := LobbyRules.normalize_display_name("Juan   Dela   Cruz")

	assert_str(normalized).is_equal("Juan Dela Cruz")


func test_normalize_display_name_replaces_curly_apostrophes() -> void:
	var normalized := LobbyRules.normalize_display_name("\u2018O\u2019Brien\u2019")

	assert_str(normalized).is_equal("'O'Brien'")


func test_validate_display_name_accepts_length_boundaries(
	case_name: String,
	raw_name: String,
	expected_name: String,
	_test_parameters := [
		["1 char minimum", "A", "A"],
		[
			"16 char maximum",
			"a".repeat(LobbyRules.MAX_DISPLAY_NAME_LENGTH),
			"a".repeat(LobbyRules.MAX_DISPLAY_NAME_LENGTH),
		],
		[
			"16 chars after edge trimming",
			"  " + "a".repeat(LobbyRules.MAX_DISPLAY_NAME_LENGTH) + "  ",
			"a".repeat(LobbyRules.MAX_DISPLAY_NAME_LENGTH),
		],
		[
			"16 chars after collapsing spaces",
			"a".repeat(8) + "   " + "b".repeat(7),
			"a".repeat(8) + " " + "b".repeat(7),
		],
	]
) -> void:
	var result := LobbyRules.validate_display_name(raw_name)

	assert_bool(result.ok).append_failure_message(case_name).is_true()
	assert_str(result.value).append_failure_message(case_name).is_equal(expected_name)


func test_validate_display_name_accepts_allowed_characters(
	case_name: String,
	raw_name: String,
	_test_parameters := [
		["Filipino tilde lowercase", "Peña"],
		["decomposed Filipino tilde", "Pen\u0303a"],
		["Filipino tilde uppercase", "Ñoño"],
		["accented Unicode letter", "José"],
		["digits and allowed punctuation", "Player_1-A.B's"],
		["digits only", "12345"],
	]
) -> void:
	var result := LobbyRules.validate_display_name(raw_name)

	assert_bool(result.ok).append_failure_message(case_name).is_true()
	assert_str(result.value).append_failure_message(case_name).is_equal(raw_name)


func test_validate_display_name_normalizes_valid_input(
	case_name: String,
	raw_name: String,
	expected_name: String,
	_test_parameters := [
		["trimmed and collapsed spaces", "  Juan   Dela   Cruz  ", "Juan Dela Cruz"],
		["right curly apostrophe", "O\u2019Brien", "O'Brien"],
		["left and right curly apostrophes", "\u2018Ali\u2019", "'Ali'"],
	]
) -> void:
	var result := LobbyRules.validate_display_name(raw_name)

	assert_bool(result.ok).append_failure_message(case_name).is_true()
	assert_str(result.value).append_failure_message(case_name).is_equal(expected_name)


func test_validate_display_name_disallowed_characters_fail_with_invalid_name(
	case_name: String,
	raw_name: String,
	_test_parameters := [
		["internal tab", "Juan\tCruz"],
		["internal newline", "Juan\nCruz"],
		["zero-width space", "Juan\u200BCruz"],
		["symbols", "Player!@#"],
		["emoji", "Player😀"],
		["stacked combining marks", "Pen\u0303\u0301a"],
		["orphan combining mark", "\u0303a"],
	]
) -> void:
	var result := LobbyRules.validate_display_name(raw_name)

	assert_bool(result.ok).append_failure_message(case_name).is_false()
	assert_str(result.code).append_failure_message(case_name).is_equal(LobbyRules.ERR_INVALID_NAME)
	assert_str(result.message).append_failure_message(case_name).is_equal(
		"Use only letters, numbers, spaces, or _ - . '"
	)


func test_validate_display_name_punctuation_only_fails_with_invalid_name(
	case_name: String,
	raw_name: String,
	_test_parameters := [
		["hyphens only", "---"],
		["underscores only", "___"],
		["periods only", "..."],
		["apostrophes only", "'''"],
		["mixed punctuation and spaces", "- _ . '"],
	]
) -> void:
	var result := LobbyRules.validate_display_name(raw_name)

	assert_bool(result.ok).append_failure_message(case_name).is_false()
	assert_str(result.code).append_failure_message(case_name).is_equal(LobbyRules.ERR_INVALID_NAME)
	assert_str(result.message).append_failure_message(case_name).is_equal(
		"Include at least one letter or number"
	)


func test_validate_display_name_too_long_fails_with_name_too_long() -> void:
	var long_name := "a".repeat(LobbyRules.MAX_DISPLAY_NAME_LENGTH + 1)

	var result: LobbyRules.ValidationResult = LobbyRules.validate_display_name(long_name)

	assert_bool(result.ok).is_false()
	assert_str(result.code).is_equal(LobbyRules.ERR_NAME_TOO_LONG)


func test_add_player_full_lobby_fails_with_lobby_full() -> void:
	var state: LobbyState = _create_lobby_with_players(LobbyState.DEFAULT_MAX_PLAYERS)

	var result: LobbyRules.ValidationResult = LobbyRules.add_player(
		state, state.lobby_code, LATE_PLAYER_ID, LATE_PLAYER_NAME
	)

	assert_bool(result.ok).is_false()
	assert_str(result.code).is_equal(LobbyRules.ERR_LOBBY_FULL)


func test_add_player_full_lobby_does_not_add_player() -> void:
	var state: LobbyState = _create_lobby_with_players(LobbyState.DEFAULT_MAX_PLAYERS)

	LobbyRules.add_player(state, state.lobby_code, LATE_PLAYER_ID, LATE_PLAYER_NAME)

	assert_bool(state.has_player(LATE_PLAYER_ID)).is_false()


func test_add_player_duplicate_name_appends_incrementing_number() -> void:
	var state: LobbyState = LobbyRules.create_lobby(HOST_ID, "wends", _create_seeded_rng())
	var first_id := StringName(PLAYER_ID_FORMAT % 1)
	var second_id := StringName(PLAYER_ID_FORMAT % 2)

	var first_result: LobbyRules.ValidationResult = LobbyRules.add_player(
		state, state.lobby_code, first_id, "wends"
	)
	LobbyRules.add_player(state, state.lobby_code, second_id, "wends")

	assert_bool(first_result.ok).is_true()
	assert_str(first_result.value).is_equal(String(first_id))
	assert_str(state.find_player(HOST_ID).display_name).is_equal("wends")
	assert_str(state.find_player(first_id).display_name).is_equal("wends (1)")
	assert_str(state.find_player(second_id).display_name).is_equal("wends (2)")


func test_add_player_duplicate_name_resolves_unique_name(
	case_name: String,
	existing_names: Array,
	raw_name: String,
	expected_name: String,
	_test_parameters := [
		["case-insensitive preserves casing", ["wends"], "Wends", "Wends (1)"],
		["truncates 16-char name", ["abcdefghijklmnop"], "abcdefghijklmnop", "abcdefghijkl (1)"],
		[
			"trims trailing space before suffix",
			["aaaaaaaaaaa bcde"],
			"aaaaaaaaaaa bcde",
			"aaaaaaaaaaa (1)",
		],
		[
			"truncated prefix collision steps to 2",
			["abcdefghijkl1111", "abcdefghijkl1111", "abcdefghijkl2222"],
			"abcdefghijkl2222",
			"abcdefghijkl (2)",
		],
	]
) -> void:
	var state: LobbyState = LobbyRules.create_lobby(
		HOST_ID, existing_names[0], _create_seeded_rng()
	)
	for index: int in range(1, existing_names.size()):
		LobbyRules.add_player(
			state, state.lobby_code, StringName(PLAYER_ID_FORMAT % index), existing_names[index]
		)
	var player_id := StringName(PLAYER_ID_FORMAT % existing_names.size())

	LobbyRules.add_player(state, state.lobby_code, player_id, raw_name)

	(
		assert_str(state.find_player(player_id).display_name)
		. append_failure_message(case_name)
		. is_equal(expected_name)
	)


func test_add_player_duplicate_name_reuses_freed_suffix_after_player_leaves() -> void:
	var state: LobbyState = LobbyRules.create_lobby(HOST_ID, "wends", _create_seeded_rng())
	var first_id := StringName(PLAYER_ID_FORMAT % 1)
	var second_id := StringName(PLAYER_ID_FORMAT % 2)
	var third_id := StringName(PLAYER_ID_FORMAT % 3)
	LobbyRules.add_player(state, state.lobby_code, first_id, "wends")
	LobbyRules.add_player(state, state.lobby_code, second_id, "wends")
	state.remove_player(first_id)

	LobbyRules.add_player(state, state.lobby_code, third_id, "wends")

	assert_str(state.find_player(third_id).display_name).is_equal("wends (1)")


func test_can_start_match_returns_whether_player_count_is_in_range(
	case_name: String,
	player_count: int,
	expected: bool,
	_test_parameters := [
		["below min players", LobbyState.DEFAULT_MIN_PLAYERS - 1, false],
		["at min players", LobbyState.DEFAULT_MIN_PLAYERS, true],
		["at max players", LobbyState.DEFAULT_MAX_PLAYERS, true],
	]
) -> void:
	var state: LobbyState = _create_lobby_with_players(player_count)

	var can_start: bool = LobbyRules.can_start_match(state, HOST_ID)

	assert_bool(can_start).append_failure_message(case_name).is_equal(expected)


func test_can_start_match_non_host_requester_returns_false() -> void:
	var state: LobbyState = _create_lobby_with_players(LobbyState.DEFAULT_MIN_PLAYERS)
	var non_host_id := StringName(PLAYER_ID_FORMAT % 1)

	var can_start: bool = LobbyRules.can_start_match(state, non_host_id)

	assert_bool(can_start).is_false()


func _create_seeded_rng(rng_seed: int = FIXED_SEED) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


# The host counts toward player_count, so the lobby holds player_count players in total.
func _create_lobby_with_players(player_count: int) -> LobbyState:
	var state: LobbyState = LobbyRules.create_lobby(HOST_ID, HOST_NAME, _create_seeded_rng())
	for index: int in range(1, player_count):
		LobbyRules.add_player(
			state,
			state.lobby_code,
			StringName(PLAYER_ID_FORMAT % index),
			PLAYER_NAME_FORMAT % index
		)
	return state
