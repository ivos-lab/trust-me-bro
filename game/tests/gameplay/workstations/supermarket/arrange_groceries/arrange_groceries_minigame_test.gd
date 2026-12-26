extends GdUnitTestSuite

## Tests opening the box, right and wrong gaps, the hint, finishing once, and starting again.

const FOLDER := "res://gameplay/workstations/supermarket/arrange_groceries/"
const SCENE := FOLDER + "arrange_groceries_minigame.tscn"
# Longer than the last item settling and the pause before the minigame ends.
const FINISH_WAIT_MSEC := 1300
# The smallest tap area the style guide allows.
const MIN_TOUCH_PX := 96.0

var _minigame: ArrangeGroceriesMinigame
var _completed_count: int


func before_test() -> void:
	_minigame = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(_minigame)
	_completed_count = 0
	_minigame.completed.connect(func() -> void: _completed_count += 1)


func test_every_item_has_one_slot_big_enough_to_hit() -> void:
	var expected_items: Array = _minigame.get_slots().map(
		func(slot: GrocerySlot) -> GroceryItem: return slot.expected_item
	)

	assert_array(expected_items).contains_exactly_in_any_order(_minigame.get_items())
	for slot: GrocerySlot in _minigame.get_slots():
		assert_float(minf(slot.size.x, slot.size.y)).is_greater_equal(MIN_TOUCH_PX)


func test_slots_never_overlap() -> void:
	var slots := _minigame.get_slots()
	for index: int in slots.size():
		for other: int in range(index + 1, slots.size()):
			var overlaps := slots[index].get_global_rect().intersects(
				slots[other].get_global_rect()
			)
			assert_bool(overlaps).is_false()


func test_items_stay_hidden_until_the_box_is_tapped() -> void:
	assert_bool(_minigame.is_box_open()).is_false()
	assert_bool(_minigame.get_items()[0].is_visible_in_tree()).is_false()

	(_minigame.get_node("%BoxClosed") as TextureButton).pressed.emit()

	assert_bool(_minigame.is_box_open()).is_true()
	assert_bool(_minigame.get_items()[0].is_visible_in_tree()).is_true()


func test_drop_on_its_own_slot_fills_the_shelf() -> void:
	_minigame.open_box()
	var slot := _minigame.get_slots()[0]

	_drag(slot.expected_item, slot.get_center())

	assert_bool(slot.expected_item.is_placed()).is_true()
	assert_bool(slot.is_filled()).is_true()


func test_drop_on_a_wrong_slot_sends_the_item_back_without_a_message() -> void:
	_minigame.open_box()
	var prompt: Label = _minigame.get_node("%PromptLabel")
	var prompt_before := prompt.text
	var slots := _minigame.get_slots()
	var item := slots[0].expected_item

	_drag(item, slots[1].get_center())
	await await_millis(FINISH_WAIT_MSEC)

	assert_bool(item.is_placed()).is_false()
	assert_bool(slots[0].is_filled()).is_false()
	assert_bool(slots[1].is_filled()).is_false()
	assert_vector(item.position).is_equal_approx(item.get_home_position(), Vector2.ONE)
	assert_str(prompt.text).is_equal(prompt_before)


func test_only_the_matching_slot_glows_while_an_item_is_held() -> void:
	_minigame.open_box()
	var slots := _minigame.get_slots()

	_send_button(slots[0].expected_item, true)
	assert_bool(slots[0].is_hint_visible()).is_true()
	assert_bool(slots[1].is_hint_visible()).is_false()

	_send_button(slots[0].expected_item, false)
	assert_bool(slots[0].is_hint_visible()).is_false()


func test_last_item_sends_completed_once() -> void:
	await _arrange_everything()

	assert_int(_completed_count).is_equal(1)


func test_hide_after_the_last_item_never_sends_completed() -> void:
	_minigame.open_box()
	_place_every_item()

	_minigame.hide()
	await await_millis(FINISH_WAIT_MSEC)

	assert_int(_completed_count).is_equal(0)


func test_close_after_the_last_item_sends_only_closed() -> void:
	var closed_count := [0]
	_minigame.closed.connect(func() -> void: closed_count[0] += 1)
	_minigame.open_box()
	_place_every_item()

	(_minigame.get_node("%CloseButton") as Button).pressed.emit()
	await await_millis(FINISH_WAIT_MSEC)

	assert_int(closed_count[0]).is_equal(1)
	assert_int(_completed_count).is_equal(0)


func test_start_after_closing_halfway_packs_the_box_again() -> void:
	_minigame.open_box()
	var slot := _minigame.get_slots()[0]
	_drag(slot.expected_item, slot.get_center())
	_minigame.hide()

	_minigame.show()
	_minigame.start()

	assert_bool(_minigame.is_box_open()).is_false()
	assert_bool(slot.is_filled()).is_false()
	for item: GroceryItem in _minigame.get_items():
		assert_bool(item.is_placed()).is_false()
		assert_vector(item.position).is_equal(item.get_home_position())


func test_start_after_finishing_can_be_completed_again() -> void:
	await _arrange_everything()

	_minigame.start()
	await _arrange_everything()

	assert_int(_completed_count).is_equal(2)


func _arrange_everything() -> void:
	_minigame.open_box()
	_place_every_item()
	await await_millis(FINISH_WAIT_MSEC)


func _place_every_item() -> void:
	for slot: GrocerySlot in _minigame.get_slots():
		_drag(slot.expected_item, slot.get_center())


func _drag(item: GroceryItem, target: Vector2) -> void:
	_send_button(item, true)
	var motion := InputEventMouseMotion.new()
	motion.position = item.size / 2.0 + target - item.get_center()
	item.gui_input.emit(motion)
	_send_button(item, false)


func _send_button(item: GroceryItem, is_pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.position = item.size / 2.0
	item.gui_input.emit(event)
