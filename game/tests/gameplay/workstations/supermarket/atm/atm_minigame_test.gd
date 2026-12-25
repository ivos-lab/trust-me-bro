extends GdUnitTestSuite

## Tests hiding the code, typing it, locked keys, wrong numbers, finishing once, and starting again.

const SCENE := "res://gameplay/workstations/supermarket/atm/atm_minigame.tscn"
# Longer than the pause after the code is accepted.
const DONE_WAIT_MSEC := 1100
# Longer than the card needs to slide back.
const RETURN_WAIT_MSEC := 400
# Longer than a tapped key stays purple.
const KEY_LOOK_WAIT_MSEC := 300
const GRAB_POINT := Vector2(100, 200)
const DRAG_STEP := Vector2(0, 330)

var _minigame: AtmMinigame
var _card: AtmCard
var _completed_count: int


func before_test() -> void:
	_minigame = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(_minigame)
	_card = _minigame.get_node("%Card")
	_completed_count = 0
	_minigame.completed.connect(func() -> void: _completed_count += 1)


func test_start_makes_a_code_of_seven_numbers() -> void:
	assert_int(_minigame.get_code().length()).is_equal(7)
	for digit: String in _minigame.get_code():
		assert_bool(digit.is_valid_int()).is_true()


func test_start_writes_the_code_on_the_tape() -> void:
	var top: Label = _minigame.get_node("%TopTapeLabel")
	var bottom: Label = _minigame.get_node("%BottomTapeLabel")

	assert_str(top.text + bottom.text).is_equal(_minigame.get_code())
	assert_int(top.text.length()).is_equal(AtmMinigame.TOP_TAPE_LENGTH)


func test_card_at_rest_covers_the_whole_tape() -> void:
	var tape: Control = _minigame.get_node("%TopTapeLabel").get_parent()

	assert_bool(_card.get_global_rect().encloses(tape.get_global_rect())).is_true()
	assert_int(_card.get_index()).is_greater(tape.get_index())


func test_dragged_card_follows_the_finger() -> void:
	_grab_card(0)

	_drag_card(0, DRAG_STEP)

	assert_bool(_card.is_held()).is_true()
	assert_vector(_card.position).is_equal(_card.get_home_position() + DRAG_STEP)


func test_dropped_card_slides_back_over_the_code() -> void:
	_grab_card(0)
	_drag_card(0, DRAG_STEP)

	_drop_card(0)
	await await_millis(RETURN_WAIT_MSEC)

	assert_bool(_card.is_held()).is_false()
	assert_vector(_card.position).is_equal(_card.get_home_position())


func test_second_finger_cannot_move_or_drop_the_card() -> void:
	_grab_card(0)

	_grab_card(1)
	_drag_card(1, DRAG_STEP)
	_drop_card(1)

	assert_bool(_card.is_held()).is_true()
	assert_vector(_card.position).is_equal(_card.get_home_position())


func test_keys_type_nothing_while_the_card_is_held() -> void:
	_grab_card(0)

	_tap_key(_minigame.get_code()[0], 1)

	assert_int(_minigame.get_typed_count()).is_equal(0)


func test_keys_type_again_after_the_card_is_dropped() -> void:
	_grab_card(0)
	_drop_card(0)

	_tap_key(_minigame.get_code()[0], 0)

	assert_int(_minigame.get_typed_count()).is_equal(1)


func test_tapped_key_looks_pressed_only_for_a_moment() -> void:
	var key: AtmKey = _minigame.get_node("%Keys").get_child(0)

	_tap_key(key.text, 0)
	assert_bool(key.is_showing_pressed()).is_true()

	await await_millis(KEY_LOOK_WAIT_MSEC)
	assert_bool(key.is_showing_pressed()).is_false()


func test_hide_while_the_card_is_held_covers_the_code_and_unlocks_the_keys() -> void:
	_grab_card(0)
	_drag_card(0, DRAG_STEP)

	_minigame.hide()
	_minigame.show()
	_minigame.start()
	_tap_key(_minigame.get_code()[0], 0)

	assert_vector(_card.position).is_equal(_card.get_home_position())
	assert_int(_minigame.get_typed_count()).is_equal(1)


func test_light_turns_on_only_after_the_whole_code() -> void:
	var light: TextureRect = _minigame.get_node("%Light")
	assert_bool(light.visible).is_false()

	_type_whole_code()
	assert_bool(light.visible).is_true()

	_minigame.start()
	assert_bool(light.visible).is_false()


func test_keypad_has_every_number_once() -> void:
	var numbers: Array = _minigame.get_node("%Keys").get_children().map(
		func(key: AtmKey) -> String: return key.text
	)

	assert_array(numbers).contains_exactly_in_any_order(
		["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]
	)


func test_type_digit_wrong_number_keeps_what_was_typed() -> void:
	_minigame.type_digit(_minigame.get_code()[0])

	_minigame.type_digit(_get_wrong_digit())

	assert_int(_minigame.get_typed_count()).is_equal(1)


func test_whole_code_sends_completed_once() -> void:
	_type_whole_code()
	# Extra taps after the last number must change nothing.
	_minigame.type_digit("0")
	await await_millis(DONE_WAIT_MSEC)
	_minigame.type_digit("0")

	assert_int(_completed_count).is_equal(1)
	assert_int(_minigame.get_typed_count()).is_equal(AtmMinigame.CODE_LENGTH)


func test_hide_after_the_last_number_never_sends_completed() -> void:
	_type_whole_code()

	_minigame.hide()
	await await_millis(DONE_WAIT_MSEC)

	assert_int(_completed_count).is_equal(0)


func test_close_after_the_last_number_sends_only_closed() -> void:
	var closed_count := [0]
	_minigame.closed.connect(func() -> void: closed_count[0] += 1)
	_type_whole_code()

	(_minigame.get_node("%CloseButton") as Button).pressed.emit()
	await await_millis(DONE_WAIT_MSEC)

	assert_int(closed_count[0]).is_equal(1)
	assert_int(_completed_count).is_equal(0)


func test_start_after_hiding_halfway_clears_what_was_typed() -> void:
	_minigame.type_digit(_minigame.get_code()[0])
	_minigame.hide()

	_minigame.show()
	_minigame.start()

	assert_int(_minigame.get_typed_count()).is_equal(0)
	for label: Label in _minigame.get_node("%TypedDigits").get_children():
		assert_str(label.text).is_equal(AtmMinigame.EMPTY_DIGIT)


func test_start_after_finishing_can_be_completed_again() -> void:
	_type_whole_code()
	await await_millis(DONE_WAIT_MSEC)

	_minigame.start()
	_type_whole_code()
	await await_millis(DONE_WAIT_MSEC)

	assert_int(_completed_count).is_equal(2)


func _type_whole_code() -> void:
	for digit: String in _minigame.get_code():
		_minigame.type_digit(digit)


func _grab_card(finger: int) -> void:
	_card.gui_input.emit(_make_touch(finger, true, GRAB_POINT))


func _drop_card(finger: int) -> void:
	_card.gui_input.emit(_make_touch(finger, false, GRAB_POINT))


func _drag_card(finger: int, step: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = GRAB_POINT + step
	_card.gui_input.emit(drag)


func _tap_key(digit: String, finger: int) -> void:
	for key: AtmKey in _minigame.get_node("%Keys").get_children():
		if key.text == digit:
			key.gui_input.emit(_make_touch(finger, true, key.size / 2.0))


func _make_touch(finger: int, is_pressed: bool, point: Vector2) -> InputEventScreenTouch:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.pressed = is_pressed
	touch.position = point
	return touch


func _get_wrong_digit() -> String:
	var next_digit := _minigame.get_code()[_minigame.get_typed_count()].to_int()
	return str((next_digit + 1) % AtmMinigame.DIGIT_COUNT)
