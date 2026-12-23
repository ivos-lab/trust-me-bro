extends GdUnitTestSuite

## Tests for remembering which posts each player has already given a verdict on.

const ANA := &"player_ana"
const BEN := &"player_ben"
const POST_A := &"post_a"
const POST_B := &"post_b"


func test_is_post_closed_no_verdict_returns_false() -> void:
	var verdicts := VerdictState.new()

	assert_bool(verdicts.is_post_closed(ANA, POST_A)).is_false()


func test_close_post_closes_it_for_the_player() -> void:
	var verdicts := VerdictState.new()

	verdicts.close_post(ANA, POST_A)

	assert_bool(verdicts.is_post_closed(ANA, POST_A)).is_true()


func test_close_post_keeps_it_open_for_other_players() -> void:
	var verdicts := VerdictState.new()

	verdicts.close_post(ANA, POST_A)

	assert_bool(verdicts.is_post_closed(BEN, POST_A)).is_false()


func test_close_post_keeps_other_posts_open() -> void:
	var verdicts := VerdictState.new()

	verdicts.close_post(ANA, POST_A)

	assert_bool(verdicts.is_post_closed(ANA, POST_B)).is_false()


func test_close_post_twice_keeps_it_closed() -> void:
	var verdicts := VerdictState.new()
	verdicts.close_post(ANA, POST_A)

	verdicts.close_post(ANA, POST_A)

	assert_bool(verdicts.is_post_closed(ANA, POST_A)).is_true()
