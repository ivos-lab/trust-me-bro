extends GdUnitTestSuite

## Tests for starting and restoring a brownout, and for the cooldown between two of them.

const BOX_A := &"box_a"
const BOX_B := &"box_b"


func test_start_power_on_starts_brownout() -> void:
	var brownout := BrownoutState.new()

	var changed: bool = brownout.start(BOX_A)

	assert_bool(changed).is_true()
	assert_bool(brownout.is_active()).is_true()


func test_start_blank_box_id_returns_false() -> void:
	var brownout := BrownoutState.new()

	var changed: bool = brownout.start(&"")

	assert_bool(changed).is_false()


func test_start_already_active_keeps_first_box() -> void:
	var brownout := BrownoutState.new()
	brownout.start(BOX_A)
	brownout.advance_cooldown(BrownoutState.COOLDOWN_SECONDS)

	var changed: bool = brownout.start(BOX_B)

	assert_bool(changed).is_false()
	assert_bool(brownout.restore(BOX_A)).is_true()


func test_start_restored_during_cooldown_returns_false() -> void:
	var brownout := BrownoutState.new()
	brownout.start(BOX_A)
	brownout.restore(BOX_A)
	brownout.advance_cooldown(BrownoutState.COOLDOWN_SECONDS - 1.0)

	var changed: bool = brownout.start(BOX_B)

	assert_bool(changed).is_false()
	assert_bool(brownout.is_active()).is_false()


func test_start_restored_after_cooldown_starts_brownout() -> void:
	var brownout := BrownoutState.new()
	brownout.start(BOX_A)
	brownout.restore(BOX_A)
	brownout.advance_cooldown(BrownoutState.COOLDOWN_SECONDS)

	var changed: bool = brownout.start(BOX_B)

	assert_bool(changed).is_true()
	assert_bool(brownout.is_active()).is_true()


func test_restore_disabled_box_ends_brownout() -> void:
	var brownout := BrownoutState.new()
	brownout.start(BOX_A)

	var changed: bool = brownout.restore(BOX_A)

	assert_bool(changed).is_true()
	assert_bool(brownout.is_active()).is_false()


func test_restore_wrong_box_keeps_brownout() -> void:
	var brownout := BrownoutState.new()
	brownout.start(BOX_A)

	var changed: bool = brownout.restore(BOX_B)

	assert_bool(changed).is_false()
	assert_bool(brownout.is_active()).is_true()


func test_restore_blank_box_id_with_power_on_returns_false() -> void:
	var brownout := BrownoutState.new()

	var changed: bool = brownout.restore(&"")

	assert_bool(changed).is_false()
