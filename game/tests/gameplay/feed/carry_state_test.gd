extends GdUnitTestSuite

## Unit tests for CarryState rules.

const POST_A := &"post_001"
const POST_B := &"post_002"


func test_carry_stores_and_swaps_open_posts() -> void:
	var state := CarryState.new()

	assert_str(String(state.get_carried_post_id())).is_equal("")
	assert_bool(state.carry(POST_A)).is_true()
	assert_that(state.get_carried_post_id()).is_equal(POST_A)

	assert_bool(state.carry(POST_B)).is_true()
	assert_that(state.get_carried_post_id()).is_equal(POST_B)


func test_carry_rejects_empty_same_or_closed_post() -> void:
	var state := CarryState.new()

	assert_bool(state.carry(&"")).is_false()
	assert_bool(state.carry(&"   ")).is_false()
	state.carry(POST_A)
	assert_bool(state.carry(POST_A)).is_false()
	assert_bool(state.carry(POST_B, true)).is_false()
	assert_that(state.get_carried_post_id()).is_equal(POST_A)


func test_drop_and_clear_if_matches_free_the_slot() -> void:
	var state := CarryState.new()

	assert_bool(state.drop()).is_false()
	state.carry(POST_A)
	assert_bool(state.clear_if_matches(POST_B)).is_false()
	assert_bool(state.clear_if_matches(POST_A)).is_true()
	assert_that(state.get_carried_post_id()).is_equal(&"")

	state.carry(POST_A)
	assert_bool(state.drop()).is_true()
	assert_that(state.get_carried_post_id()).is_equal(&"")


func test_reconcile_clears_only_missing_or_closed_posts() -> void:
	var state := CarryState.new()

	assert_bool(state.reconcile([POST_A], [])).is_false()

	state.carry(POST_A)
	assert_bool(state.reconcile([POST_A, POST_B], [POST_B])).is_false()
	assert_that(state.get_carried_post_id()).is_equal(POST_A)

	assert_bool(state.reconcile([POST_B], [])).is_true()
	assert_that(state.get_carried_post_id()).is_equal(&"")

	state.carry(POST_B)
	assert_bool(state.reconcile([POST_A, POST_B], [POST_B])).is_true()
	assert_that(state.get_carried_post_id()).is_equal(&"")
