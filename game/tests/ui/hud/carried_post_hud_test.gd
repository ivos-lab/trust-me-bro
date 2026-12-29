extends GdUnitTestSuite

const HUD_SCENE := preload("res://ui/hud/carried_post_hud.tscn")


func test_root_ignores_mouse_and_contains_no_role_text() -> void:
	var hud: CarriedPostHud = auto_free(HUD_SCENE.instantiate())
	add_child(hud)

	assert_int(hud.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	_assert_no_role_text(hud)


func test_empty_state_toggles_open_posts_prompt_and_emits_open_feed() -> void:
	var hud: CarriedPostHud = auto_free(HUD_SCENE.instantiate())
	add_child(hud)

	var empty_button: Button = hud.get_node("%EmptyButton")
	var compact_button: Button = hud.get_node("%CompactButton")
	var open_feed_count: Array[bool] = []
	var on_open_feed := func() -> void: open_feed_count.append(true)
	hud.open_feed_requested.connect(on_open_feed)

	assert_bool(empty_button.visible).is_true()
	assert_bool(compact_button.visible).is_false()
	assert_bool(empty_button.disabled).is_true()
	assert_str(empty_button.text).is_equal("Waiting for posts...")

	empty_button.pressed.emit()
	assert_int(open_feed_count.size()).is_equal(0)

	hud.set_has_open_posts(true)
	assert_bool(empty_button.disabled).is_false()
	assert_str(empty_button.text).is_equal("Carry a post from Feed")

	empty_button.pressed.emit()
	assert_int(open_feed_count.size()).is_equal(1)

	hud.set_has_open_posts(false)
	assert_bool(empty_button.disabled).is_true()
	assert_str(empty_button.text).is_equal("Waiting for posts...")
	hud.open_feed_requested.disconnect(on_open_feed)


func test_set_carried_post_populates_compact_and_expands_or_collapses() -> void:
	var hud: CarriedPostHud = auto_free(HUD_SCENE.instantiate())
	add_child(hud)

	var empty_button: Button = hud.get_node("%EmptyButton")
	var compact_button: Button = hud.get_node("%CompactButton")
	var compact_tag: Label = hud.get_node("%CompactTagLabel")
	var compact_source: Label = hud.get_node("%CompactSourceLabel")
	var compact_text: Label = hud.get_node("%CompactTextLabel")
	var expanded_source: Label = hud.get_node("%ExpandedSourceLabel")
	var expanded_posted_at: Label = hud.get_node("%ExpandedPostedAtLabel")
	var expanded_body: Label = hud.get_node("%ExpandedBodyLabel")
	var expanded_counts: Label = hud.get_node("%ExpandedCountsLabel")
	var collapse_button: Button = hud.get_node("%CollapseButton")
	var backdrop: ColorRect = hud.get_node("%ExpandedBackdrop")

	var post := _make_post(&"post_001", "Mirasol Desk", "Classes resume at noon.", 120, 45)
	hud.set_carried_post(post)

	assert_bool(empty_button.visible).is_false()
	assert_bool(compact_button.visible).is_true()
	assert_str(compact_tag.text).is_equal("Carrying")
	assert_str(compact_source.text).is_equal("Mirasol Desk")
	assert_str(compact_text.text).is_equal("Classes resume at noon.")
	assert_str(expanded_source.text).is_equal("Mirasol Desk")
	assert_str(expanded_posted_at.text).is_equal("2 hours ago")
	assert_str(expanded_body.text).is_equal("Classes resume at noon.")
	assert_str(expanded_counts.text).is_equal("120 likes · 45 shares")
	assert_bool(hud.is_expanded()).is_false()
	_assert_no_role_text(hud)

	compact_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_true()

	collapse_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_false()

	compact_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_true()

	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	backdrop.gui_input.emit(click)
	assert_bool(hud.is_expanded()).is_false()

	compact_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_true()

	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	backdrop.gui_input.emit(touch)
	assert_bool(hud.is_expanded()).is_false()


func test_drop_switch_and_clearing_post_collapse_and_emit_signals() -> void:
	var hud: CarriedPostHud = auto_free(HUD_SCENE.instantiate())
	add_child(hud)

	var empty_button: Button = hud.get_node("%EmptyButton")
	var compact_button: Button = hud.get_node("%CompactButton")
	var drop_button: Button = hud.get_node("%DropButton")
	var switch_button: Button = hud.get_node("%SwitchButton")
	var drop_count: Array[bool] = []
	var open_feed_count: Array[bool] = []
	var on_drop := func() -> void: drop_count.append(true)
	var on_open_feed := func() -> void: open_feed_count.append(true)
	hud.drop_requested.connect(on_drop)
	hud.open_feed_requested.connect(on_open_feed)

	hud.set_has_open_posts(true)
	hud.set_carried_post(
		_make_post(&"post_002", "Town Radio", "Water truck arrives at 5 PM.", 8, 3)
	)

	compact_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_true()

	drop_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_false()
	assert_int(drop_count.size()).is_equal(1)

	compact_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_true()

	switch_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_false()
	assert_int(open_feed_count.size()).is_equal(1)

	compact_button.pressed.emit()
	assert_bool(hud.is_expanded()).is_true()

	hud.set_carried_post(null)
	assert_bool(hud.is_expanded()).is_false()
	assert_bool(compact_button.visible).is_false()
	assert_bool(empty_button.visible).is_true()

	hud.drop_requested.disconnect(on_drop)
	hud.open_feed_requested.disconnect(on_open_feed)


func _assert_no_role_text(root: Node) -> void:
	for child: Node in root.get_children():
		if child is Label:
			var label: Label = child
			assert_str(label.text).not_contains("Citizen")
			assert_str(label.text).not_contains("Peddler")
		_assert_no_role_text(child)


func _make_post(
	post_id: StringName, source: String, text: String, likes: int, shares: int
) -> FeedPost:
	return FeedPost.new(post_id, source, text, "2 hours ago", likes, 1.0, shares, [])
