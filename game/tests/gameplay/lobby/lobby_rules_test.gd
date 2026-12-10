extends GdUnitTestSuite

const HOST_ID := "host"
const HOST_NAME := "Host"
const LATE_PLAYER_ID := "late_player"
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
	var non_host_id: String = PLAYER_ID_FORMAT % 1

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
		LobbyRules.add_player(state, state.lobby_code, PLAYER_ID_FORMAT % index, PLAYER_NAME_FORMAT % index)
	return state
