extends GdUnitTestSuite

## Tests for the post list a workstation shows before a check.

const POST_LIST_SCENE := preload("res://gameplay/workstations/post_list.tscn")

var _list: PostList
var _picked_ids: Array[StringName] = []


func before_test() -> void:
	_picked_ids.clear()
	_list = auto_free(POST_LIST_SCENE.instantiate())
	add_child(_list)
	_list.post_picked.connect(func(post_id: StringName) -> void: _picked_ids.append(post_id))


func test_show_options_shows_each_post_as_a_feed_card() -> void:
	_list.show_options([_make_option(&"post_001")])

	var card: FeedPostCard = _get_items()[0].get_node("%Card")
	var body_label: Label = card.get_node("%BodyLabel")
	assert_str(String(card.get_post_id())).is_equal("post_001")
	assert_str(body_label.text).is_equal("Text of post_001")


func test_show_options_puts_saved_posts_first_and_labels_them() -> void:
	_list.show_options([_make_option(&"post_001"), _make_option(&"post_002", true)])

	var items := _get_items()
	assert_str(String(_get_post_id(items[0]))).is_equal("post_002")
	assert_bool(_get_saved_label(items[0]).visible).is_true()
	assert_bool(_get_saved_label(items[1]).visible).is_false()


func test_check_button_picks_its_post_and_covers_until_uncovered() -> void:
	_list.show_options([_make_option(&"post_001"), _make_option(&"post_002")])

	var check_button: Button = _get_items()[1].get_node("%CheckButton")
	check_button.pressed.emit()

	assert_array(_picked_ids).contains_exactly([&"post_002"])
	assert_bool(_list.visible).is_true()

	_list.uncover()
	await get_tree().create_timer(0.6).timeout
	assert_bool(_list.visible).is_false()
	assert_array(_get_items()).is_empty()


func test_uncover_during_the_pick_still_folds_the_list_away() -> void:
	# The host's own phone is answered before post_picked returns.
	_list.post_picked.connect(func(_post_id: StringName) -> void: _list.uncover())
	_list.show_options([_make_option(&"post_001")])

	var check_button: Button = _get_items()[0].get_node("%CheckButton")
	check_button.pressed.emit()
	await get_tree().create_timer(0.6).timeout

	assert_bool(_list.visible).is_false()


func test_cover_folds_away_when_no_reply_comes() -> void:
	_list.show_options([_make_option(&"post_001")])
	var check_button: Button = _get_items()[0].get_node("%CheckButton")
	check_button.pressed.emit()

	await get_tree().create_timer(PostList.COVER_TIMEOUT_SEC + 0.6).timeout

	assert_bool(_list.visible).is_false()


func test_uncover_leaves_an_open_list_alone() -> void:
	_list.show_options([_make_option(&"post_001")])

	_list.uncover()
	await get_tree().create_timer(0.6).timeout

	assert_bool(_list.visible).is_true()
	assert_int(_get_items().size()).is_equal(1)


func test_cancel_folds_the_list_away() -> void:
	_list.show_options([_make_option(&"post_001")])

	var cancel_button: Button = _list.get_node("%CancelButton")
	cancel_button.pressed.emit()
	await get_tree().create_timer(0.6).timeout

	assert_bool(_list.visible).is_false()
	assert_array(_picked_ids).is_empty()


func test_reopening_during_fold_keeps_new_posts_and_ignores_double_tap() -> void:
	_list.show_options([_make_option(&"post_001")])
	var check_button: Button = _get_items()[0].get_node("%CheckButton")
	check_button.pressed.emit()
	check_button.pressed.emit()
	assert_array(_picked_ids).contains_exactly([&"post_001"])
	_list.uncover()
	_list.show_options([_make_option(&"post_002")])
	await get_tree().create_timer(1.0).timeout
	assert_bool(_list.visible).is_true()
	assert_str(String(_get_post_id(_get_items()[0]))).is_equal("post_002")


func test_opening_comments_does_not_pick_the_post() -> void:
	_list.show_options([_make_option(&"post_001")])

	var card: FeedPostCard = _get_items()[0].get_node("%Card")
	var comments_button: Button = card.get_node("%CommentsToggleButton")
	comments_button.pressed.emit()

	assert_bool(card.is_comments_expanded()).is_true()
	assert_array(_picked_ids).is_empty()
	assert_bool(_list.visible).is_true()


func test_show_options_adds_the_rest_of_a_long_list_over_the_next_frames() -> void:
	var options: Array[PostOption] = []
	for i: int in range(PostList.FIRST_ITEMS_COUNT + 2):
		options.append(_make_option(StringName("post_%03d" % i)))

	_list.show_options(options)
	assert_int(_get_items().size()).is_equal(PostList.FIRST_ITEMS_COUNT)

	await await_idle_frame()
	await await_idle_frame()
	await await_idle_frame()
	assert_int(_get_items().size()).is_equal(options.size())
	assert_str(String(_get_post_id(_get_items()[-1]))).is_equal(String(options[-1].post.id))


func test_close_stops_adding_posts() -> void:
	var options: Array[PostOption] = []
	for i: int in range(PostList.FIRST_ITEMS_COUNT + 2):
		options.append(_make_option(StringName("post_%03d" % i)))
	_list.show_options(options)

	_list.close()
	await await_idle_frame()
	await await_idle_frame()

	assert_array(_get_items()).is_empty()


func _make_option(post_id: StringName, is_saved: bool = false) -> PostOption:
	var comment := CommentResource.new()
	comment.commenter = "@reader"
	comment.text = "Is this real?"
	var post := FeedPost.new(
		post_id, "Source", "Text of %s" % post_id, "1h ago", 10, 0.0, 2, [comment]
	)
	return PostOption.new(post, is_saved)


func _get_items() -> Array[Node]:
	return _list.get_node("%Rows").get_children()


func _get_post_id(item: Node) -> StringName:
	var card: FeedPostCard = item.get_node("%Card")
	return card.get_post_id()


func _get_saved_label(item: Node) -> Label:
	return item.get_node("%SavedLabel")
