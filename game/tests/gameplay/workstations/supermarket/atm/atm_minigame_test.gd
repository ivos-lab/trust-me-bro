extends GdUnitTestSuite

## Tests typing the code, wrong numbers, finishing once, and starting again.

const SCENE := "res://gameplay/workstations/supermarket/atm/atm_minigame.tscn"
# Longer than the pause after the code is accepted.
const DONE_WAIT_MSEC := 1100

var _minigame: AtmMinigame
var _completed_count: int


func before_test() -> void:
	_minigame = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(_minigame)
	_completed_count = 0
	_minigame.completed.connect(func() -> void: _completed_count += 1)


func test_start_makes_a_code_of_eight_numbers() -> void:
	assert_int(_minigame.get_code().length()).is_equal(AtmMinigame.CODE_LENGTH)
	for digit: String in _minigame.get_code():
		assert_bool(digit.is_valid_int()).is_true()


func test_start_shows_the_code_on_the_card() -> void:
	var shown := ""
	for label: Label in _minigame.get_node("%CardDigits").get_children():
		shown += label.text

	assert_str(shown).is_equal(_minigame.get_code())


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

	(_minigame.get_node("%CloseButton") as TextureButton).pressed.emit()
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


func _get_wrong_digit() -> String:
	var next_digit := _minigame.get_code()[_minigame.get_typed_count()].to_int()
	return str((next_digit + 1) % AtmMinigame.DIGIT_COUNT)
