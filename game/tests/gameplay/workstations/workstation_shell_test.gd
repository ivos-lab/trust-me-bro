extends GdUnitTestSuite

## Tests for the shared workstation shell chrome, signals, and state transitions.

const SHELL_SCENE := preload("res://gameplay/workstations/workstation_shell.tscn")

var _shell: WorkstationShell
var _close_count := 0
var _verdicts: Array[VerdictState.Verdict] = []
var _torn_ids: Array[StringName] = []
var _check_again_count := 0


func before_test() -> void:
	_close_count = 0
	_verdicts.clear()
	_torn_ids.clear()
	_check_again_count = 0
	_shell = auto_free(SHELL_SCENE.instantiate())
	add_child(_shell)
	_shell.close_pressed.connect(func() -> void: _close_count += 1)
	_shell.verdict_pressed.connect(
		func(verdict: VerdictState.Verdict) -> void: _verdicts.append(verdict)
	)
	_shell.tear_pressed.connect(
		func(workstation_id: StringName) -> void: _torn_ids.append(workstation_id)
	)
	_shell.check_again_pressed.connect(func() -> void: _check_again_count += 1)


func test_starts_closed_with_blocking_screen_hidden() -> void:
	assert_bool(_shell.is_screen_open()).is_false()
	assert_bool(_shell.get_node("%Screen").visible).is_false()
	assert_bool(_shell.get_node("%RecordAreaGuide").visible).is_false()
	assert_bool(_shell.get_node("%BrownoutOverlay").visible).is_false()
	assert_bool(_shell.get_node("%NoticeToast").visible).is_false()


func test_close_button_and_back_to_town_emit_close_pressed() -> void:
	var close_button: Button = _shell.get_node("%CloseButton")
	var back_button: Button = _shell.get_node("%BackToTownButton")

	close_button.pressed.emit()
	back_button.pressed.emit()

	assert_int(_close_count).is_equal(2)


func test_close_button_fits_top_right_of_safe_frame() -> void:
	var frame: Control = _shell.get_node("%SafeFrame")
	var close_button: Button = _shell.get_node("%CloseButton")
	var post_drawer: PostDrawer = _shell.get_node("%PostDrawer")

	_shell.open("Farm")

	var close_rect := close_button.get_rect()
	assert_bool(Rect2(Vector2.ZERO, frame.size).encloses(close_rect)).is_true()
	assert_float(close_rect.get_center().x).is_greater(frame.size.x / 2.0)
	assert_float(close_rect.end.y).is_less(post_drawer.position.y)


func test_verdict_buttons_share_identical_style_and_emit_verdicts() -> void:
	var verdict_bar: VerdictBar = _shell.get_node("%VerdictBar")
	var buttons := verdict_bar.get_buttons()
	assert_int(buttons.size()).is_equal(3)

	var first_variation: StringName = buttons[0].theme_type_variation
	for button: Button in buttons:
		assert_str(String(button.theme_type_variation)).is_equal(String(first_variation))
		button.pressed.emit()

	(
		assert_array(_verdicts)
		. contains_exactly(
			[
				VerdictState.Verdict.SHARE,
				VerdictState.Verdict.REPORT,
				VerdictState.Verdict.UNDECIDED,
			]
		)
	)


func test_post_drawer_toggles_width_and_clears_stale_post() -> void:
	var drawer: PostDrawer = _shell.get_node("%PostDrawer")
	var slot: RecordSlot = _shell.get_node("%RecordSlot")
	var tab: Button = _shell.get_node("%PostDrawerTab")
	var hide_button: Button = _shell.get_node("%HidePostButton")
	var post := FeedPost.new(&"post_001", "Pulo News", "Classes suspended.", "2h ago", 42, 0.0, 9)

	_shell.open("Farm")
	_shell.show_post(post)
	var slot_rect_open := slot.get_rect()
	assert_bool(drawer.is_open()).is_true()
	assert_float(drawer.custom_minimum_size.x).is_equal(PostDrawer.OPEN_WIDTH_PX)
	assert_str(drawer.get_node("%DrawerPostSource").text).is_equal("Pulo News")
	assert_str(drawer.get_node("%DrawerCounts").text).is_equal("42 likes · 9 shares")

	hide_button.pressed.emit()
	assert_bool(drawer.is_open()).is_false()
	assert_float(drawer.custom_minimum_size.x).is_equal(PostDrawer.CLOSED_WIDTH_PX)
	assert_object(slot.get_rect()).is_equal(slot_rect_open)

	tab.pressed.emit()
	assert_bool(drawer.is_open()).is_true()
	assert_float(drawer.custom_minimum_size.x).is_equal(PostDrawer.OPEN_WIDTH_PX)
	assert_object(slot.get_rect()).is_equal(slot_rect_open)

	_shell.close()
	assert_bool(drawer.is_open()).is_false()
	assert_str(drawer.get_node("%DrawerPostSource").text).is_empty()
	assert_str(drawer.get_node("%DrawerPostText").text).is_empty()


func test_set_backdrop_shows_texture_and_clears_on_close() -> void:
	var texture := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	_shell.open("Farm", null, texture)

	assert_bool(_shell.get_node("%BackdropTexture").visible).is_true()
	assert_bool(_shell.get_node("%Backdrop").visible).is_false()

	_shell.close()
	assert_bool(_shell.get_node("%BackdropTexture").visible).is_false()
	assert_bool(_shell.get_node("%Backdrop").visible).is_true()


func test_show_nothing_disables_verdicts_and_hides_tear() -> void:
	_shell.show_nothing()

	var verdict_bar: VerdictBar = _shell.get_node("%VerdictBar")
	for button: Button in verdict_bar.get_buttons():
		assert_bool(button.disabled).is_true()
	assert_bool(_shell.get_node("%TearButton").visible).is_false()
	assert_bool(_shell.get_node("%CheckAgainButton").visible).is_false()
	assert_bool(_shell.get_node("%RecordSlot").get_node("%EmptyState").visible).is_true()


func test_show_torn_disables_verdicts_and_swaps_check_again() -> void:
	var slot: RecordSlot = _shell.get_node("%RecordSlot")
	_shell.show_record(&"farm", Control.new())
	_shell.show_torn(&"farm", "", true)

	var verdict_bar: VerdictBar = _shell.get_node("%VerdictBar")
	for button: Button in verdict_bar.get_buttons():
		assert_bool(button.disabled).is_true()
	assert_bool(_shell.get_node("%TearButton").visible).is_false()
	assert_bool(_shell.get_node("%CheckAgainButton").visible).is_true()
	assert_str(slot.get_node("%TornTitleLabel").text).is_equal(RecordSlot.DEFAULT_TORN_TITLE)

	_shell.get_node("%CheckAgainButton").pressed.emit()
	assert_int(_check_again_count).is_equal(1)

	_shell.show_torn(&"farm", "Private feedback.", false)
	assert_bool(_shell.get_node("%CheckAgainButton").visible).is_false()
	assert_str(slot.get_node("%TornMessageLabel").text).is_equal("Private feedback.")


func test_show_record_after_tear_reenables_verdicts() -> void:
	_shell.show_record(&"farm", Control.new())
	_shell.show_torn(&"farm")

	_shell.show_record(&"farm", Control.new())

	var verdict_bar: VerdictBar = _shell.get_node("%VerdictBar")
	for button: Button in verdict_bar.get_buttons():
		assert_bool(button.disabled).is_false()


func test_tear_emits_current_workstation_and_disables_at_zero() -> void:
	_shell.set_tears_left(1)
	_shell.show_record(&"farm", Control.new())

	var tear_button: Button = _shell.get_node("%TearButton")
	assert_str(tear_button.text).is_equal("Tear · 1")
	tear_button.pressed.emit()
	assert_array(_torn_ids).contains_exactly([&"farm"])

	_shell.set_tears_left(0)
	assert_bool(tear_button.disabled).is_true()
	assert_str(tear_button.text).is_equal("Tear · 0")


func test_brownout_while_closed_keeps_workstation_hidden() -> void:
	var screen: Control = _shell.get_node("%Screen")
	var brownout_overlay: Control = _shell.get_node("%BrownoutOverlay")

	_shell.show_brownout(true)

	assert_bool(screen.visible).is_false()
	assert_bool(brownout_overlay.visible).is_false()


func test_brownout_during_exit_does_not_reopen_workstation() -> void:
	var brownout_overlay: Control = _shell.get_node("%BrownoutOverlay")
	_shell.open("Farm")
	_shell.close_animated()

	_shell.show_brownout(true)

	assert_bool(_shell.is_screen_open()).is_false()
	assert_bool(brownout_overlay.visible).is_false()


func test_brownout_shows_overlay_and_hides_close_button() -> void:
	_shell.open("Farm")
	_shell.show_brownout(true)

	assert_bool(_shell.get_node("%BrownoutOverlay").visible).is_true()
	assert_bool(_shell.get_node("%CloseButton").visible).is_false()
	assert_bool(_shell.get_node("%BackToTownButton").visible).is_true()

	_shell.show_brownout(false)
	assert_bool(_shell.get_node("%BrownoutOverlay").visible).is_false()
	assert_bool(_shell.get_node("%CloseButton").visible).is_true()


func test_notice_toast_shows_even_when_screen_is_closed() -> void:
	assert_bool(_shell.is_screen_open()).is_false()

	_shell.show_notice("You already answered this post.", false)

	assert_bool(_shell.get_node("%NoticeToast").visible).is_true()
	assert_str(_shell.get_node("%NoticeLabel").text).is_equal("You already answered this post.")


func test_verdict_result_shows_neutral_stamp_and_private_message() -> void:
	_shell.show_verdict_result(VerdictState.Verdict.UNDECIDED, true, true)

	assert_bool(_shell.get_node("%ActionLayer").visible).is_false()
	assert_bool(_shell.get_node("%ResultCard").visible).is_true()
	assert_str(_shell.get_node("%ResultStampLabel").text).is_equal("UNDECIDED")
	assert_str(_shell.get_node("%ResultMessageLabel").text).is_equal(
		"%s\n%s" % [_shell.correct_undecided_message, WorkstationShell.VOTED_OUT_MESSAGE]
	)


func test_reopening_during_exit_keeps_new_record_and_restores_input() -> void:
	_shell.open("Farm")
	_shell.show_record(&"farm", Control.new())
	_shell.close_animated()
	assert_bool(_shell.is_screen_open()).is_false()
	var frame: Control = _shell.get_node("%SafeFrame")
	assert_int(frame.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_DISABLED)
	_shell.open("Farm")
	var replacement := Control.new()
	_shell.show_record(&"farm", replacement)
	await get_tree().create_timer(1.0).timeout
	assert_bool(replacement.is_visible_in_tree()).is_true()
	assert_int(frame.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)


func test_check_again_interrupts_tear_without_hiding_replacement() -> void:
	_shell.show_record(&"farm", Control.new())
	_shell.show_torn(&"farm")
	var replacement := Control.new()
	_shell.show_record(&"farm", replacement)
	await get_tree().create_timer(1.0).timeout
	assert_bool(replacement.is_visible_in_tree()).is_true()
	assert_bool(_shell.get_node("%RecordSlot").get_node("%TornState").visible).is_false()


func test_drawer_enters_from_left_and_reopens_at_full_height() -> void:
	_shell.open("Farm")
	_shell.show_post(FeedPost.new(&"post_001", "News", "Post", "2h", 1, 0.0, 1))
	var drawer: PostDrawer = _shell.get_node("%PostDrawer")
	var panel: Control = _shell.get_node("%PostDrawerPanel")
	assert_bool(panel.offset_transform_position.x < 0.0).is_true()
	assert_object(drawer.offset_transform_scale).is_equal(Vector2.ONE)
	drawer.set_open(false)
	assert_int(panel.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_DISABLED)
	drawer.set_open(true)
	await get_tree().create_timer(1.0).timeout
	assert_bool(panel.is_visible_in_tree()).is_true()
	assert_object(panel.offset_transform_position).is_equal(Vector2.ZERO)
	assert_int(panel.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)


func test_closing_during_drawer_slide_clears_old_motion() -> void:
	var post := FeedPost.new(&"post_001", "News", "Post", "2h", 1, 0.0, 1)
	_shell.open("Farm")
	_shell.show_post(post)
	var drawer: PostDrawer = _shell.get_node("%PostDrawer")
	drawer.set_open(false)
	_shell.close()
	_shell.open("Farm")
	_shell.show_post(post)
	await get_tree().create_timer(1.0).timeout
	assert_bool(drawer.get_node("%PostDrawerPanel").is_visible_in_tree()).is_true()
