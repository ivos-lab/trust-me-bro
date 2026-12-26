extends GdUnitTestSuite

## Tests aiming, missing, finishing once, stopping early, and starting again.

const SCENE := "res://gameplay/workstations/barangay_gym/shoot_hoops/shoot_hoops_minigame.tscn"
const FLICK_PX := 200.0
# Longer than a flight, a fall and the bounce back together.
const SHOT_WAIT_MSEC := 2_500

var _minigame: ShootHoopsMinigame
var _ball: Basketball
var _completed_count: int


func before_test() -> void:
	_minigame = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(_minigame)
	_ball = _minigame.get_node("%Ball")
	_completed_count = 0
	_minigame.completed.connect(func() -> void: _completed_count += 1)


func test_judge_shot_splits_in_rim_and_miss(
	offset_px: float,
	expected: ShootHoopsMinigame.Shot,
	_test_parameters := [
		[0.0, ShootHoopsMinigame.Shot.IN],
		[61.0, ShootHoopsMinigame.Shot.IN],
		[-61.0, ShootHoopsMinigame.Shot.IN],
		[62.0, ShootHoopsMinigame.Shot.RIM],
		[-124.0, ShootHoopsMinigame.Shot.RIM],
		[125.0, ShootHoopsMinigame.Shot.MISS],
	]
) -> void:
	assert_int(ShootHoopsMinigame.judge_shot(offset_px)).is_equal(expected)


func test_flick_at_hoop_counts_a_basket() -> void:
	_flick_at_hoop()
	await _ball.returned

	assert_int(_minigame.get_baskets_made()).is_equal(1)


func test_basket_moves_the_ball_to_the_next_spot() -> void:
	_flick_at_hoop()
	await _ball.returned

	assert_vector(_ball.get_center()).is_equal_approx(ShootHoopsMinigame.SPOTS[1], Vector2.ONE)


func test_flick_far_from_hoop_only_sends_the_ball_back() -> void:
	_flick(Vector2(FLICK_PX, -FLICK_PX))
	await _ball.returned

	assert_int(_minigame.get_baskets_made()).is_equal(0)
	assert_vector(_ball.get_center()).is_equal_approx(ShootHoopsMinigame.SPOTS[0], Vector2.ONE)


func test_tap_does_not_shoot() -> void:
	_flick(Vector2.ZERO)

	assert_bool(_ball.can_flick()).is_true()


func test_pull_back_before_flick_still_shoots() -> void:
	_send_button(true, Vector2.ZERO)
	_send_motion(Vector2(0.0, FLICK_PX))
	_send_button(false, Vector2.ZERO)
	await _ball.returned

	assert_int(_minigame.get_baskets_made()).is_equal(1)


func test_flick_while_ball_is_flying_is_ignored() -> void:
	_flick_at_hoop()

	_flick(Vector2(FLICK_PX, -FLICK_PX))
	await _ball.returned

	assert_int(_minigame.get_baskets_made()).is_equal(1)


func test_last_basket_sends_completed_once() -> void:
	await _make_all_baskets()

	assert_int(_completed_count).is_equal(1)
	assert_int(_minigame.get_baskets_made()).is_equal(ShootHoopsMinigame.BASKETS_NEEDED)


func test_hide_after_last_flick_never_sends_completed() -> void:
	await _make_baskets(ShootHoopsMinigame.BASKETS_NEEDED - 1)
	_flick_at_hoop()

	_minigame.hide()
	await await_millis(SHOT_WAIT_MSEC)

	assert_int(_completed_count).is_equal(0)


func test_close_after_last_flick_sends_only_closed() -> void:
	var closed_count := [0]
	_minigame.closed.connect(func() -> void: closed_count[0] += 1)
	await _make_baskets(ShootHoopsMinigame.BASKETS_NEEDED - 1)
	_flick_at_hoop()

	(_minigame.get_node("%CloseButton") as Button).pressed.emit()
	await await_millis(SHOT_WAIT_MSEC)

	assert_int(closed_count[0]).is_equal(1)
	assert_int(_completed_count).is_equal(0)


func test_start_after_hiding_mid_flight_resets_everything() -> void:
	await _make_baskets(1)
	_flick_at_hoop()
	_minigame.hide()

	_minigame.show()
	_minigame.start()

	assert_int(_minigame.get_baskets_made()).is_equal(0)
	assert_bool(_ball.can_flick()).is_true()
	assert_vector(_ball.get_center()).is_equal_approx(ShootHoopsMinigame.SPOTS[0], Vector2.ONE)


func test_start_after_finishing_can_be_completed_again() -> void:
	await _make_all_baskets()

	_minigame.start()
	await _make_all_baskets()

	assert_int(_completed_count).is_equal(2)


func _make_all_baskets() -> void:
	await _make_baskets(ShootHoopsMinigame.BASKETS_NEEDED - 1)
	_flick_at_hoop()
	await _minigame.completed


func _make_baskets(count: int) -> void:
	for _index: int in count:
		_flick_at_hoop()
		await _ball.returned


func _flick_at_hoop() -> void:
	var direction := ShootHoopsMinigame.HOOP_CENTER - _ball.get_center()
	_flick(direction.normalized() * FLICK_PX)


func _flick(finger_move: Vector2) -> void:
	_send_button(true, Vector2.ZERO)
	_send_motion(finger_move)
	_send_button(false, finger_move)


func _send_button(is_pressed: bool, finger: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.global_position = finger
	_ball.gui_input.emit(event)


func _send_motion(finger: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.global_position = finger
	_ball.gui_input.emit(event)
