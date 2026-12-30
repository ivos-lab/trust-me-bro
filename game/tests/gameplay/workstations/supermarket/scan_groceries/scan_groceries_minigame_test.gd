extends GdUnitTestSuite

## Tests scanning, letting go too early, finishing once, and starting again.

const SCENE := "res://gameplay/workstations/supermarket/scan_groceries/scan_groceries_minigame.tscn"
const HALF_SCAN_SEC := ScanGroceriesMinigame.SCAN_SEC / 2.0
# Longer than an item dropping in and the bag settling, so every tween has ended.
const ANIMATION_WAIT_MSEC := 1_200
const ITEM_COUNT := 5

var _minigame: ScanGroceriesMinigame
var _completed_count: int


func before_test() -> void:
	_minigame = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(_minigame)
	# Only the tests move the scan forward.
	_minigame.set_process(false)
	_completed_count = 0
	_minigame.completed.connect(func() -> void: _completed_count += 1)


func test_start_picks_five_different_groceries() -> void:
	var textures: Array[Texture2D] = []
	for item: GroceryItem in _minigame.get_items():
		if not textures.has(item.texture):
			textures.append(item.texture)

	assert_int(textures.size()).is_equal(ITEM_COUNT)
	assert_array(_minigame.grocery_textures).contains(textures)


func test_drop_too_early_keeps_front_items_in_front() -> void:
	var item := _minigame.get_items()[0]
	_drag_to_scanner(item)

	_release(item)

	assert_int(item.get_index()).is_equal(0)


func test_advance_scan_item_held_long_enough_scans_it() -> void:
	var item := _minigame.get_items()[0]
	_drag_to_scanner(item)

	_minigame.advance_scan(ScanGroceriesMinigame.SCAN_SEC)

	assert_int(_minigame.get_scanned_count()).is_equal(1)
	assert_bool(item.is_packed()).is_true()


func test_drop_too_early_sends_the_item_home() -> void:
	var item := _minigame.get_items()[0]
	_drag_to_scanner(item)
	_minigame.advance_scan(HALF_SCAN_SEC)

	_release(item)
	await await_millis(ANIMATION_WAIT_MSEC)

	assert_int(_minigame.get_scanned_count()).is_equal(0)
	assert_vector(item.position).is_equal_approx(item.get_home_position(), Vector2.ONE)


func test_drop_too_early_loses_the_scan_progress() -> void:
	var item := _minigame.get_items()[0]
	_drag_to_scanner(item)
	_minigame.advance_scan(HALF_SCAN_SEC)
	_release(item)

	_drag_to_scanner(item)
	_minigame.advance_scan(HALF_SCAN_SEC)

	assert_int(_minigame.get_scanned_count()).is_equal(0)


func test_advance_scan_item_away_from_scanner_scans_nothing() -> void:
	_press(_minigame.get_items()[0])

	_minigame.advance_scan(ScanGroceriesMinigame.SCAN_SEC)

	assert_int(_minigame.get_scanned_count()).is_equal(0)


func test_all_items_scanned_sends_completed_once() -> void:
	_scan_all_items()
	await await_millis(ANIMATION_WAIT_MSEC)

	assert_int(_completed_count).is_equal(1)


func test_hide_after_last_scan_never_sends_completed() -> void:
	_scan_all_items()

	_minigame.hide()
	await await_millis(ANIMATION_WAIT_MSEC)

	assert_int(_completed_count).is_equal(0)


func test_close_after_last_scan_sends_only_closed() -> void:
	var closed_count := [0]
	_minigame.closed.connect(func() -> void: closed_count[0] += 1)
	_scan_all_items()

	(_minigame.get_node("%CloseButton") as Button).pressed.emit()
	await await_millis(ANIMATION_WAIT_MSEC)

	assert_int(closed_count[0]).is_equal(1)
	assert_int(_completed_count).is_equal(0)


func test_start_after_hiding_mid_scan_resets_everything() -> void:
	var item := _minigame.get_items()[0]
	_drag_to_scanner(item)
	_minigame.advance_scan(HALF_SCAN_SEC)
	_minigame.hide()

	_minigame.show()
	_minigame.start()
	_minigame.advance_scan(ScanGroceriesMinigame.SCAN_SEC)

	assert_int(_minigame.get_scanned_count()).is_equal(0)
	assert_vector(item.position).is_equal(item.get_home_position())


func test_start_after_finishing_can_be_completed_again() -> void:
	_scan_all_items()
	await await_millis(ANIMATION_WAIT_MSEC)

	_minigame.start()
	_scan_all_items()
	await await_millis(ANIMATION_WAIT_MSEC)

	assert_int(_completed_count).is_equal(2)


func _scan_all_items() -> void:
	for item: GroceryItem in _minigame.get_items():
		_drag_to_scanner(item)
		_minigame.advance_scan(ScanGroceriesMinigame.SCAN_SEC)


func _drag_to_scanner(item: GroceryItem) -> void:
	_press(item)
	var scan_zone: Control = _minigame.get_node("%ScanZone")
	var motion := InputEventMouseMotion.new()
	motion.position = item.size / 2.0 + scan_zone.get_global_rect().get_center() - item.get_center()
	item.gui_input.emit(motion)


func _press(item: GroceryItem) -> void:
	_send_button(item, true, item.size / 2.0)


func _release(item: GroceryItem) -> void:
	_send_button(item, false, item.size / 2.0)


func _send_button(item: GroceryItem, is_pressed: bool, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.position = point
	item.gui_input.emit(event)
