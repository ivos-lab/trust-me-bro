extends GdUnitTestSuite

## Tests right and wrong slots, the order of the sections, finishing once, and starting again.

const FOLDER := "res://gameplay/workstations/supermarket/arrange_groceries/"
const SCENE := FOLDER + "arrange_groceries_minigame.tscn"
const SECTION_COUNT := 3
# Longer than one item settling and the pause before the next section.
const SECTION_WAIT_MSEC := 1300

var _minigame: ArrangeGroceriesMinigame
var _completed_count: int


func before_test() -> void:
	_minigame = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(_minigame)
	_completed_count = 0
	_minigame.completed.connect(func() -> void: _completed_count += 1)


func test_every_section_has_one_slot_for_each_item() -> void:
	assert_int(_minigame.get_sections().size()).is_equal(SECTION_COUNT)
	for section: ArrangeSection in _minigame.get_sections():
		var expected_items: Array = section.get_slots().map(
			func(slot: GrocerySlot) -> GroceryItem: return slot.expected_item
		)
		assert_array(expected_items).contains_exactly_in_any_order(section.get_items())


func test_drop_on_its_own_slot_places_the_item() -> void:
	var slot := _minigame.get_current_section().get_slots()[0]

	_drag(slot.expected_item, slot.get_center())

	assert_bool(slot.expected_item.is_placed()).is_true()


func test_drop_on_a_wrong_slot_sends_the_item_home() -> void:
	var slots := _minigame.get_current_section().get_slots()
	var item := slots[0].expected_item

	_drag(item, slots[1].get_center())
	await await_millis(SECTION_WAIT_MSEC)

	assert_bool(item.is_placed()).is_false()
	assert_vector(item.position).is_equal_approx(item.get_home_position(), Vector2.ONE)


func test_finished_section_leads_to_the_next_one() -> void:
	_arrange_current_section()
	await await_millis(SECTION_WAIT_MSEC)

	assert_object(_minigame.get_current_section()).is_same(_minigame.get_sections()[1])
	assert_bool(_minigame.get_sections()[0].visible).is_false()
	assert_bool(_minigame.get_sections()[1].visible).is_true()
	assert_int(_completed_count).is_equal(0)


func test_last_section_sends_completed_once() -> void:
	await _arrange_every_section()

	assert_int(_completed_count).is_equal(1)


func test_hide_after_the_last_item_never_sends_completed() -> void:
	for section: int in SECTION_COUNT - 1:
		_arrange_current_section()
		await await_millis(SECTION_WAIT_MSEC)
	_arrange_current_section()

	_minigame.hide()
	await await_millis(SECTION_WAIT_MSEC)

	assert_int(_completed_count).is_equal(0)


func test_close_during_the_pause_sends_only_closed() -> void:
	var closed_count := [0]
	_minigame.closed.connect(func() -> void: closed_count[0] += 1)
	_arrange_current_section()

	(_minigame.get_node("%CloseButton") as TextureButton).pressed.emit()
	await await_millis(SECTION_WAIT_MSEC)

	assert_int(closed_count[0]).is_equal(1)
	assert_object(_minigame.get_current_section()).is_same(_minigame.get_sections()[0])


func test_start_after_closing_halfway_begins_at_the_first_section() -> void:
	_arrange_current_section()
	await await_millis(SECTION_WAIT_MSEC)
	_minigame.hide()

	_minigame.show()
	_minigame.start()

	assert_object(_minigame.get_current_section()).is_same(_minigame.get_sections()[0])
	for item: GroceryItem in _minigame.get_current_section().get_items():
		assert_bool(item.is_placed()).is_false()
		assert_vector(item.position).is_equal(item.get_home_position())


func test_start_after_finishing_can_be_completed_again() -> void:
	await _arrange_every_section()

	_minigame.start()
	await _arrange_every_section()

	assert_int(_completed_count).is_equal(2)


func _arrange_every_section() -> void:
	for section: int in SECTION_COUNT:
		_arrange_current_section()
		await await_millis(SECTION_WAIT_MSEC)


func _arrange_current_section() -> void:
	for slot: GrocerySlot in _minigame.get_current_section().get_slots():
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
