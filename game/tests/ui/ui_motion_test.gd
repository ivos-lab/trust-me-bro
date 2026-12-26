extends GdUnitTestSuite

# Longer than any move.
const FINISH_SEC := 5.0
const HALFWAY_SEC := 0.1

var _swap_count := 0
var _was_covered := false


func before_test() -> void:
	_swap_count = 0
	_was_covered = false


func test_every_move_ends_at_rest() -> void:
	var part := _create_part()
	var moves: Array[Callable] = [
		UiMotion.press_button.bind(part),
		UiMotion.turn_card_over.bind(part, _count_swap),
		UiMotion.fold_in.bind(part),
		UiMotion.fold_out.bind(part),
		UiMotion.change_screen.bind(part, _count_swap),
	]

	for move: Callable in moves:
		var tween: Tween = move.call()
		tween.custom_step(FINISH_SEC)

		assert_vector(part.offset_transform_scale).is_equal(Vector2.ONE)
		assert_float(part.offset_transform_rotation).is_zero()


func test_pieces_fold_in_one_after_another() -> void:
	var whole := _create_part()
	var first := _create_part()
	var second := _create_part()

	var tween := UiMotion.fold_in(whole, [first, second] as Array[Control])
	tween.custom_step(UiMotion.FOLD_STEP_SEC * 1.5)

	assert_float(first.offset_transform_scale.y).is_greater(0.0)
	assert_vector(second.offset_transform_scale).is_equal(Vector2.ZERO)


func test_fold_out_hides_the_part() -> void:
	var part := _create_part()

	UiMotion.fold_out(part).custom_step(FINISH_SEC)

	assert_bool(part.visible).is_false()


func test_a_part_reopened_while_it_folds_out_stays_visible() -> void:
	var part := _create_part()

	UiMotion.fold_out(part).custom_step(HALFWAY_SEC)
	UiMotion.fold_in(part).custom_step(FINISH_SEC)

	assert_bool(part.visible).is_true()
	assert_vector(part.offset_transform_scale).is_equal(Vector2.ONE)


func test_two_quick_turns_swap_the_side_twice() -> void:
	var card := _create_part()

	UiMotion.turn_card_over(card, _count_swap).custom_step(HALFWAY_SEC)
	UiMotion.turn_card_over(card, _count_swap).custom_step(FINISH_SEC)

	assert_int(_swap_count).is_equal(2)


func test_the_screen_changes_only_while_the_cover_is_full() -> void:
	var cover := _create_part()

	UiMotion.change_screen(cover, _check_cover.bind(cover)).custom_step(FINISH_SEC)

	assert_int(_swap_count).is_equal(1)
	assert_bool(_was_covered).is_true()
	assert_bool(cover.visible).is_false()


func test_a_move_keeps_the_part_in_its_place() -> void:
	var row: HBoxContainer = auto_free(HBoxContainer.new())
	add_child(row)
	var parts: Array[Control] = []
	for index: int in range(2):
		var part := Control.new()
		part.custom_minimum_size = Vector2(100, 100)
		row.add_child(part)
		parts.append(part)
	await get_tree().process_frame
	var rect_before := parts[1].get_global_rect()

	UiMotion.fold_in(parts[0]).custom_step(HALFWAY_SEC)
	await get_tree().process_frame

	assert_that(parts[1].get_global_rect()).is_equal(rect_before)


func _create_part() -> Control:
	var part: Control = auto_free(Control.new())
	part.size = Vector2(100, 100)
	add_child(part)
	return part


func _count_swap() -> void:
	_swap_count += 1


func _check_cover(cover: Control) -> void:
	_swap_count += 1
	_was_covered = cover.offset_transform_scale.y >= 1.0
