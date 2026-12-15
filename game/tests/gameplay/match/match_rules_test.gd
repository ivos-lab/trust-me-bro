extends GdUnitTestSuite

const HOST_ID := "host"
const PLAYER_ID := "player"
const DROPPED_ID := "dropped"


func test_is_reveal_done_every_connected_player_done_returns_true() -> void:
	var connected_ids: Array[String] = [HOST_ID, PLAYER_ID]
	var done_ids: Array[String] = [PLAYER_ID, HOST_ID]

	var is_done: bool = MatchRules.is_reveal_done(connected_ids, done_ids)

	assert_bool(is_done).is_true()


func test_is_reveal_done_one_connected_player_not_done_returns_false() -> void:
	var connected_ids: Array[String] = [HOST_ID, PLAYER_ID]
	var done_ids: Array[String] = [HOST_ID]

	var is_done: bool = MatchRules.is_reveal_done(connected_ids, done_ids)

	assert_bool(is_done).is_false()


func test_is_reveal_done_nobody_done_returns_false() -> void:
	var connected_ids: Array[String] = [HOST_ID, PLAYER_ID]
	var done_ids: Array[String] = []

	var is_done: bool = MatchRules.is_reveal_done(connected_ids, done_ids)

	assert_bool(is_done).is_false()


func test_is_reveal_done_player_left_before_tapping_does_not_hold_it_up() -> void:
	var connected_ids: Array[String] = [HOST_ID]
	var done_ids: Array[String] = [HOST_ID]

	var is_done: bool = MatchRules.is_reveal_done(connected_ids, done_ids)

	assert_bool(is_done).is_true()


func test_is_reveal_done_done_id_of_dropped_player_is_ignored() -> void:
	var connected_ids: Array[String] = [HOST_ID, PLAYER_ID]
	var done_ids: Array[String] = [HOST_ID, DROPPED_ID]

	var is_done: bool = MatchRules.is_reveal_done(connected_ids, done_ids)

	assert_bool(is_done).is_false()


func test_is_reveal_done_no_connected_players_returns_false() -> void:
	var connected_ids: Array[String] = []
	var done_ids: Array[String] = [HOST_ID]

	var is_done: bool = MatchRules.is_reveal_done(connected_ids, done_ids)

	assert_bool(is_done).is_false()
