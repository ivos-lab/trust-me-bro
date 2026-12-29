extends GdUnitTestSuite

## Unit tests for CarryState rules.

const POST_A := &"post_001"
const POST_B := &"post_002"
const POST_C := &"post_003"


func test_starts_empty_handed() -> void:
	var state := CarryState.new()

	assert_bool(state.has_carried_post()).is_false()
	assert_str(String(state.get_carried_post_id())).is_equal("")
	assert_bool(state.is_carrying(&"")).is_false()
	assert_bool(state.is_carrying(POST_A)).is_false()


func test_carry_stores_open_post_id() -> void:
	var state := CarryState.new()

	var changed := state.carry(POST_A)

	assert_bool(changed).is_true()
	assert_bool(state.has_carried_post()).is_true()
	assert_str(String(state.get_carried_post_id())).is_equal(String(POST_A))
	assert_bool(state.is_carrying(POST_A)).is_true()


func test_carry_rejects_empty_and_whitespace_ids() -> void:
	var state := CarryState.new()

	assert_bool(state.carry(&"")).is_false()
	assert_bool(state.carry(&"   ")).is_false()
	assert_bool(state.has_carried_post()).is_false()


func test_carry_rejects_closed_post_and_keeps_current_post() -> void:
	var state := CarryState.new()
	state.carry(POST_A)

	var changed := state.carry(POST_B, true)

	assert_bool(changed).is_false()
	assert_bool(state.is_carrying(POST_A)).is_true()


func test_carry_rejects_same_post_id() -> void:
	var state := CarryState.new()
	state.carry(POST_A)

	var changed := state.carry(POST_A)

	assert_bool(changed).is_false()
	assert_bool(state.is_carrying(POST_A)).is_true()


func test_carry_swaps_directly_to_another_open_post() -> void:
	var state := CarryState.new()
	state.carry(POST_A)

	var changed := state.carry(POST_B)

	assert_bool(changed).is_true()
	assert_bool(state.is_carrying(POST_A)).is_false()
	assert_bool(state.is_carrying(POST_B)).is_true()


func test_drop_clears_carried_post_and_returns_false_when_empty() -> void:
	var state := CarryState.new()

	assert_bool(state.drop()).is_false()

	state.carry(POST_A)
	assert_bool(state.drop()).is_true()
	assert_bool(state.has_carried_post()).is_false()
	assert_bool(state.drop()).is_false()


func test_clear_if_matches_only_clears_matching_post() -> void:
	var state := CarryState.new()

	assert_bool(state.clear_if_matches(POST_A)).is_false()

	state.carry(POST_A)
	assert_bool(state.clear_if_matches(POST_B)).is_false()
	assert_bool(state.is_carrying(POST_A)).is_true()

	assert_bool(state.clear_if_matches(POST_A)).is_true()
	assert_bool(state.has_carried_post()).is_false()


func test_reconcile_when_empty_returns_false() -> void:
	var state := CarryState.new()

	assert_bool(state.reconcile([POST_A], [])).is_false()
	assert_bool(state.has_carried_post()).is_false()


func test_reconcile_keeps_open_landed_post() -> void:
	var state := CarryState.new()
	state.carry(POST_A)

	var cleared := state.reconcile([POST_A, POST_B], [POST_B])

	assert_bool(cleared).is_false()
	assert_bool(state.is_carrying(POST_A)).is_true()


func test_reconcile_clears_missing_landed_post() -> void:
	var state := CarryState.new()
	state.carry(POST_A)

	var cleared := state.reconcile([POST_B, POST_C], [])

	assert_bool(cleared).is_true()
	assert_bool(state.has_carried_post()).is_false()


func test_reconcile_clears_closed_post() -> void:
	var state := CarryState.new()
	state.carry(POST_B)

	var cleared := state.reconcile([POST_A, POST_B], [POST_B])

	assert_bool(cleared).is_true()
	assert_bool(state.has_carried_post()).is_false()
