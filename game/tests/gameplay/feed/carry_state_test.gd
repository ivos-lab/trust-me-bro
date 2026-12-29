extends GdUnitTestSuite


func test_carry_validates_id_swaps_and_rejects_duplicates_or_closed() -> void:
	var state := CarryState.new()

	assert_bool(state.has_carried_post()).is_false()
	assert_str(String(state.get_carried_post_id())).is_equal("")
	assert_bool(state.is_carrying(&"")).is_false()
	assert_bool(state.is_carrying(&"post_001")).is_false()
	assert_bool(state.drop()).is_false()

	assert_bool(state.carry(&"")).is_false()
	assert_bool(state.carry(&"   ")).is_false()
	assert_bool(state.carry(&"post_001", true)).is_false()
	assert_bool(state.has_carried_post()).is_false()

	assert_bool(state.carry(&"post_001")).is_true()
	assert_bool(state.has_carried_post()).is_true()
	assert_str(String(state.get_carried_post_id())).is_equal("post_001")
	assert_bool(state.is_carrying(&"post_001")).is_true()
	assert_bool(state.carry(&"post_001")).is_false()

	assert_bool(state.carry(&"post_002")).is_true()
	assert_str(String(state.get_carried_post_id())).is_equal("post_002")
	assert_bool(state.is_carrying(&"post_001")).is_false()
	assert_bool(state.is_carrying(&"post_002")).is_true()

	assert_bool(state.carry(&"post_003", true)).is_false()
	assert_str(String(state.get_carried_post_id())).is_equal("post_002")


func test_drop_and_clear_if_matches() -> void:
	var state := CarryState.new()

	assert_bool(state.clear_if_matches(&"post_001")).is_false()

	assert_bool(state.carry(&"post_001")).is_true()
	assert_bool(state.clear_if_matches(&"post_002")).is_false()
	assert_bool(state.is_carrying(&"post_001")).is_true()

	assert_bool(state.clear_if_matches(&"post_001")).is_true()
	assert_bool(state.has_carried_post()).is_false()

	assert_bool(state.carry(&"post_002")).is_true()
	assert_bool(state.drop()).is_true()
	assert_bool(state.has_carried_post()).is_false()
	assert_bool(state.drop()).is_false()


func test_reconcile_clears_missing_or_closed_carried_post() -> void:
	var state := CarryState.new()

	assert_bool(state.reconcile([&"post_001"], [])).is_false()

	state.carry(&"post_001")
	assert_bool(state.reconcile([&"post_001", &"post_002"], [&"post_002"])).is_false()
	assert_bool(state.is_carrying(&"post_001")).is_true()

	assert_bool(state.reconcile([&"post_002"], [])).is_true()
	assert_bool(state.has_carried_post()).is_false()

	state.carry(&"post_002")
	assert_bool(state.reconcile([&"post_002"], [&"post_002"])).is_true()
	assert_bool(state.has_carried_post()).is_false()
