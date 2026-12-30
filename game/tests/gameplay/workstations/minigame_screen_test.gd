extends GdUnitTestSuite

## Tests for MinigameScreen lifecycle, signal forwarding, and cancellation.

const MINIGAME_SCREEN_SCENE := preload("res://gameplay/workstations/minigame_screen.tscn")

var _screen: MinigameScreen
var _close_count := 0
var _completed_count := 0


func before_test() -> void:
	_close_count = 0
	_completed_count = 0
	_screen = auto_free(MINIGAME_SCREEN_SCENE.instantiate())
	add_child(_screen)
	_screen.close_pressed.connect(_on_close_pressed)
	_screen.activity_completed.connect(_on_activity_completed)


func test_starts_closed_with_blocking_screen_hidden() -> void:
	var blocker: Control = _screen.get_node("%Screen")
	var backdrop: ColorRect = _screen.get_node("%Backdrop")

	assert_bool(blocker.visible).is_false()
	assert_int(backdrop.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)


func test_close_button_emits_close_pressed() -> void:
	var close_button: Button = _screen.get_node("%CloseButton")

	close_button.pressed.emit()

	assert_int(_close_count).is_equal(1)


func test_close_button_fits_top_right_of_safe_frame() -> void:
	var frame: Control = _screen.get_node("%SafeFrame")
	var close_button: Button = _screen.get_node("%CloseButton")

	var close_rect := close_button.get_rect()
	assert_bool(Rect2(Vector2.ZERO, frame.size).encloses(close_rect)).is_true()
	assert_float(close_rect.get_center().x).is_greater(frame.size.x / 2.0)


func test_open_mounts_starts_and_forwards_completed() -> void:
	var activity := FakeMinigame.new()

	_screen.open(activity)
	activity.completed.emit()

	assert_bool(_screen.get_node("%Screen").visible).is_true()
	assert_object(activity.get_parent()).is_same(_screen.get_node("%ActivitySlot"))
	assert_int(activity.start_calls).is_equal(1)
	assert_int(_completed_count).is_equal(1)


func test_close_stops_disconnects_hides_and_frees_activity() -> void:
	var activity := FakeMinigame.new()
	_screen.open(activity)

	_screen.close()
	activity.completed.emit()
	await get_tree().process_frame

	assert_bool(_screen.get_node("%Screen").visible).is_false()
	assert_int(_completed_count).is_equal(0)
	assert_bool(is_instance_valid(activity)).is_false()


func test_close_is_safe_before_open_and_when_called_twice() -> void:
	_screen.close()

	var activity := FakeMinigame.new()
	_screen.open(activity)
	_screen.close()
	_screen.close()
	await get_tree().process_frame

	assert_bool(_screen.get_node("%Screen").visible).is_false()
	assert_bool(is_instance_valid(activity)).is_false()


func test_close_animated_stops_and_disconnects_immediately_before_hiding() -> void:
	var activity := FakeMinigame.new()
	_screen.open(activity)

	_screen.close_animated()
	activity.completed.emit()

	assert_int(activity.stop_calls).is_equal(1)
	assert_int(_completed_count).is_equal(0)
	assert_bool(_screen.get_node("%Screen").visible).is_true()

	_screen.close()
	await get_tree().process_frame

	assert_bool(_screen.get_node("%Screen").visible).is_false()
	assert_bool(is_instance_valid(activity)).is_false()


func test_open_after_an_animated_close_shows_the_activity_in_place() -> void:
	var slot: Control = _screen.get_node("%ActivitySlot")
	_screen.open(FakeMinigame.new())
	_screen.close_animated()

	_screen.open(FakeMinigame.new())

	assert_bool(slot.is_visible_in_tree()).is_true()
	assert_vector(slot.offset_transform_scale).is_equal(Vector2.ONE)


func test_open_replaces_previous_activity_and_stops_old_signal() -> void:
	var first := FakeMinigame.new()
	var second := FakeMinigame.new()
	_screen.open(first)

	_screen.open(second)
	first.completed.emit()
	second.completed.emit()
	await get_tree().process_frame

	assert_int(second.start_calls).is_equal(1)
	assert_int(_completed_count).is_equal(1)
	assert_bool(is_instance_valid(first)).is_false()
	assert_bool(is_instance_valid(second)).is_true()


func _on_close_pressed() -> void:
	_close_count += 1


func _on_activity_completed() -> void:
	_completed_count += 1


class FakeMinigame:
	extends WorkstationMinigame
	var start_calls := 0
	var stop_calls := 0

	func start() -> void:
		start_calls += 1

	func stop() -> void:
		stop_calls += 1
