extends GdUnitTestSuite

const FEED_SCENE := preload("res://gameplay/feed/feed.tscn")
const FEED_POST_CARD_SCENE := preload("res://gameplay/feed/feed_post_card.tscn")


func test_post_card_displays_shares_lazy_expands_comments_and_hides_action_row() -> void:
	var card: FeedPostCard = auto_free(FEED_POST_CARD_SCENE.instantiate())
	add_child(card)

	var avatar_label: Label = card.get_node("%AvatarLabel")
	var likes_label: Label = card.get_node("%LikesLabel")
	var shares_label: Label = card.get_node("%SharesLabel")
	var comments_button: Button = card.get_node("%CommentsToggleButton")
	var comments_section: VBoxContainer = card.get_node("%CommentsSection")
	var action_row: HBoxContainer = card.get_node("%ActionRow")

	assert_bool(action_row.visible).is_false()
	assert_int(comments_section.get_child_count()).is_equal(0)

	var comments := _make_comments(3)
	card.set_post(
		_make_feed_post(&"post_001", "@mirasol_desk", "Clinic opens at 8 AM.", 1185, 274, comments)
	)

	assert_str(avatar_label.text).is_equal("M")
	assert_str(likes_label.text).is_equal("1,185 likes")
	assert_str(shares_label.text).is_equal("274 shares")
	assert_bool(comments_button.visible).is_true()
	assert_str(comments_button.text).is_equal("Comments (3)")
	assert_bool(card.is_comments_expanded()).is_false()
	assert_bool(comments_section.visible).is_false()
	assert_int(comments_section.get_child_count()).is_equal(0)
	assert_bool(action_row.visible).is_false()

	card.toggle_comments()
	assert_bool(card.is_comments_expanded()).is_true()
	assert_bool(comments_section.visible).is_true()
	assert_str(comments_button.text).is_equal("Hide comments")
	assert_int(comments_section.get_child_count()).is_equal(3)

	var first_item: FeedCommentItem = comments_section.get_child(0)
	var first_commenter: Label = first_item.get_node("%CommenterLabel")
	var first_body: Label = first_item.get_node("%CommentTextLabel")
	assert_str(first_commenter.text).is_equal("@commenter_1")
	assert_str(first_body.text).is_equal("Comment body 1")

	card.toggle_comments()
	assert_bool(card.is_comments_expanded()).is_false()
	assert_bool(comments_section.visible).is_false()
	assert_str(comments_button.text).is_equal("Comments (3)")


func test_feed_tracks_unread_badge_newest_first_order_and_open_close() -> void:
	var feed: Feed = auto_free(FEED_SCENE.instantiate())
	add_child(feed)

	var card_list: VBoxContainer = feed.get_node("%CardList")
	var unread_badge: PanelContainer = feed.get_node("%UnreadBadge")
	var unread_label: Label = feed.get_node("%UnreadCountLabel")
	var opened_count: Array[bool] = []
	var closed_count: Array[bool] = []
	var on_opened := func() -> void: opened_count.append(true)
	var on_closed := func() -> void: closed_count.append(true)
	feed.opened.connect(on_opened)
	feed.closed.connect(on_closed)

	assert_int(card_list.get_child_count()).is_equal(0)
	assert_bool(feed.is_open()).is_false()
	assert_int(feed.get_unread_count()).is_equal(0)
	assert_bool(unread_badge.visible).is_false()

	feed.add_post(_make_feed_post(&"post_001", "Source 1", "First post", 10, 2))
	feed.add_post(_make_feed_post(&"post_002", "Source 2", "Second post", 20, 4))

	assert_int(feed.get_unread_count()).is_equal(2)
	assert_bool(unread_badge.visible).is_true()
	assert_str(unread_label.text).is_equal("2")

	feed.open()
	assert_bool(feed.is_open()).is_true()
	assert_int(opened_count.size()).is_equal(1)
	assert_int(feed.get_unread_count()).is_equal(0)
	assert_bool(unread_badge.visible).is_false()

	feed.add_post(_make_feed_post(&"post_003", "Source 3", "Third post", 30, 6))
	assert_int(feed.get_unread_count()).is_equal(0)
	assert_int(card_list.get_child_count()).is_equal(3)

	var first_card: FeedPostCard = card_list.get_child(0)
	var second_card: FeedPostCard = card_list.get_child(1)
	var third_card: FeedPostCard = card_list.get_child(2)
	assert_str(String(first_card.get_post_id())).is_equal("post_003")
	assert_str(String(second_card.get_post_id())).is_equal("post_002")
	assert_str(String(third_card.get_post_id())).is_equal("post_001")

	feed.close()
	assert_bool(feed.is_open()).is_false()
	assert_int(closed_count.size()).is_equal(1)
	feed.opened.disconnect(on_opened)
	feed.closed.disconnect(on_closed)


func test_set_posts_preserves_unread_across_resync() -> void:
	var feed: Feed = auto_free(FEED_SCENE.instantiate())
	add_child(feed)

	var p1 := _make_feed_post(&"post_001", "Source 1", "First post", 10, 2)
	var p2 := _make_feed_post(&"post_002", "Source 2", "Second post", 20, 4)
	var p3 := _make_feed_post(&"post_003", "Source 3", "Third post", 30, 6)

	feed.add_post(p1)
	feed.set_posts([p2, p1])
	assert_int(feed.get_unread_count()).is_equal(2)

	feed.open()
	feed.close()
	feed.set_posts([p2, p1])
	assert_int(feed.get_unread_count()).is_equal(0)

	feed.set_posts([p3, p2, p1])
	assert_int(feed.get_unread_count()).is_equal(1)

	feed.set_posts([])
	assert_int(feed.get_unread_count()).is_equal(0)


func test_scrolled_down_arrival_preserves_scroll_and_shows_new_posts_pill() -> void:
	var viewport_host: Control = auto_free(Control.new())
	viewport_host.size = Vector2(1280.0, 720.0)
	add_child(viewport_host)

	var feed: Feed = auto_free(FEED_SCENE.instantiate())
	viewport_host.add_child(feed)

	var initial_posts: Array[FeedPost] = []
	for index: int in range(8):
		initial_posts.append(
			_make_feed_post(
				StringName("post_%03d" % (index + 1)),
				"Town Desk %d" % (index + 1),
				(
					"Routine update number %d posted for students to read in the phone feed."
					% (index + 1)
				),
				20 + index,
				5 + index
			)
		)
	feed.set_posts(initial_posts)
	feed.open()

	await get_tree().process_frame
	await get_tree().process_frame

	var feed_scroll: ScrollContainer = feed.get_node("%FeedScroll")
	var card_list: VBoxContainer = feed.get_node("%CardList")
	var new_posts_pill: Button = feed.get_node("%NewPostsPill")
	feed_scroll.scroll_vertical = 150
	var before_scroll := feed_scroll.scroll_vertical
	assert_int(before_scroll).is_greater(0)
	assert_bool(new_posts_pill.visible).is_false()

	var long_body := (
		"Breaking barangay bulletin with a long multi-line message that forces "
		+ "word wrapping across several lines inside the 520px phone feed so the card "
		+ "grows taller than its preview box height before scroll offset adjusts."
	)
	feed.add_post(_make_feed_post(&"post_099", "Lunaria Times", long_body, 1185, 274))

	await get_tree().process_frame
	await get_tree().process_frame

	var new_card: FeedPostCard = card_list.get_child(0)
	var separation: int = card_list.get_theme_constant(&"separation")
	var expected_scroll := before_scroll + ceili(new_card.size.y) + separation

	assert_str(String(new_card.get_post_id())).is_equal("post_099")
	assert_float(new_card.size.y).is_greater(0.0)
	assert_int(feed_scroll.scroll_vertical).is_equal(expected_scroll)
	assert_bool(new_posts_pill.visible).is_true()

	new_posts_pill.pressed.emit()
	assert_int(feed_scroll.scroll_vertical).is_equal(0)
	assert_bool(new_posts_pill.visible).is_false()

	# Reopening with no unread posts keeps scroll position; reopening with unread jumps to top.
	feed_scroll.scroll_vertical = 150
	feed.close()
	feed.open()
	assert_int(feed_scroll.scroll_vertical).is_greater(0)

	feed.close()
	feed.add_post(_make_feed_post(&"post_100", "Town Desk", "Unread arrival", 50, 12))
	assert_int(feed.get_unread_count()).is_equal(1)
	feed.open()
	assert_int(feed_scroll.scroll_vertical).is_equal(0)
	assert_int(feed.get_unread_count()).is_equal(0)


func test_post_card_carry_modes_and_add_action_handles_parented_and_unparented_controls() -> void:
	var card: FeedPostCard = auto_free(FEED_POST_CARD_SCENE.instantiate())
	add_child(card)
	card.set_post(_make_feed_post(&"post_001", "Town Desk", "Check the bulletin.", 15, 4))

	var carry_row: HBoxContainer = card.get_node("%CarryRow")
	var carry_status: Label = card.get_node("%CarryStatusLabel")
	var carry_button: Button = card.get_node("%CarryButton")
	var action_row: HBoxContainer = card.get_node("%ActionRow")
	var pressed_ids: Array[StringName] = []
	var on_pressed := func(post_id: StringName) -> void: pressed_ids.append(post_id)
	card.carry_action_pressed.connect(on_pressed)

	assert_bool(carry_row.visible).is_false()

	card.set_carry_mode(FeedPostCard.CarryMode.AVAILABLE)
	assert_bool(carry_row.visible).is_true()
	assert_bool(carry_status.visible).is_false()
	assert_bool(carry_button.disabled).is_false()
	assert_str(carry_button.text).is_equal("Carry")
	carry_button.pressed.emit()
	assert_int(pressed_ids.size()).is_equal(1)
	assert_str(String(pressed_ids[0])).is_equal("post_001")

	card.set_carry_mode(FeedPostCard.CarryMode.CARRIED)
	assert_bool(carry_row.visible).is_true()
	assert_bool(carry_status.visible).is_true()
	assert_str(carry_status.text).is_equal("Carrying")
	assert_bool(carry_button.disabled).is_false()
	assert_str(carry_button.text).is_equal("Drop")
	carry_button.pressed.emit()
	assert_int(pressed_ids.size()).is_equal(2)

	card.set_carry_mode(FeedPostCard.CarryMode.ANSWERED)
	assert_bool(carry_row.visible).is_true()
	assert_bool(carry_status.visible).is_true()
	assert_str(carry_status.text).is_equal("Answered")
	assert_bool(carry_button.disabled).is_true()
	assert_str(carry_button.text).is_equal("Answered")
	carry_button.pressed.emit()
	assert_int(pressed_ids.size()).is_equal(2)

	card.set_carry_mode(FeedPostCard.CarryMode.NONE)
	assert_bool(carry_row.visible).is_false()

	var unparented_label := Label.new()
	card.add_action(unparented_label)
	var holder: Control = auto_free(Control.new())
	add_child(holder)
	var parented_button := Button.new()
	holder.add_child(parented_button)
	card.add_action(parented_button)

	assert_bool(action_row.visible).is_true()
	assert_object(unparented_label.get_parent()).is_same(action_row)
	assert_object(parented_button.get_parent()).is_same(action_row)
	card.carry_action_pressed.disconnect(on_pressed)


func test_feed_carry_auto_closes_and_drop_keeps_feed_open() -> void:
	var feed: Feed = auto_free(FEED_SCENE.instantiate())
	add_child(feed)

	var carry_events: Array[StringName] = []
	var drop_count: Array[bool] = []
	var on_carry := func(post_id: StringName) -> void: carry_events.append(post_id)
	var on_drop := func() -> void: drop_count.append(true)
	feed.carry_requested.connect(on_carry)
	feed.drop_requested.connect(on_drop)

	feed.add_post(_make_feed_post(&"post_001", "Source 1", "First post", 10, 2))
	feed.add_post(_make_feed_post(&"post_002", "Source 2", "Second post", 20, 4))
	feed.open()

	var card_list: VBoxContainer = feed.get_node("%CardList")
	var newest_card: FeedPostCard = card_list.get_child(0)
	var older_card: FeedPostCard = card_list.get_child(1)
	var newest_button: Button = newest_card.get_node("%CarryButton")
	var older_button: Button = older_card.get_node("%CarryButton")

	assert_str(newest_button.text).is_equal("Carry")
	newest_button.pressed.emit()
	assert_int(carry_events.size()).is_equal(1)
	assert_str(String(carry_events[0])).is_equal("post_002")
	assert_bool(feed.is_open()).is_false()

	feed.set_carried_post_id(&"post_002")
	assert_str(newest_button.text).is_equal("Drop")
	assert_str(older_button.text).is_equal("Carry")

	feed.open()
	newest_button.pressed.emit()
	assert_int(drop_count.size()).is_equal(1)
	assert_bool(feed.is_open()).is_true()

	older_button.pressed.emit()
	assert_int(carry_events.size()).is_equal(2)
	assert_str(String(carry_events[1])).is_equal("post_001")
	assert_bool(feed.is_open()).is_false()

	feed.carry_requested.disconnect(on_carry)
	feed.drop_requested.disconnect(on_drop)


func test_feed_filter_tabs_empty_states_and_unread_preservation() -> void:
	var feed: Feed = auto_free(FEED_SCENE.instantiate())
	add_child(feed)

	var card_list: VBoxContainer = feed.get_node("%CardList")
	var empty_label: Label = feed.get_node("%EmptyLabel")
	var to_check_btn: Button = feed.get_node("%ToCheckFilterButton")
	var answered_btn: Button = feed.get_node("%AnsweredFilterButton")
	var all_btn: Button = feed.get_node("%AllFilterButton")

	assert_int(feed.get_filter()).is_equal(Feed.FilterMode.TO_CHECK)
	assert_bool(to_check_btn.button_pressed).is_true()
	assert_bool(empty_label.visible).is_true()
	assert_str(empty_label.text).is_equal("Waiting for posts...")

	feed.add_post(_make_feed_post(&"post_001", "Source 1", "First post", 10, 2))
	feed.add_post(_make_feed_post(&"post_002", "Source 2", "Second post", 20, 4))
	assert_int(feed.get_unread_count()).is_equal(2)
	assert_bool(empty_label.visible).is_false()

	feed.set_closed_post_ids([&"post_001"])
	var newest_card: FeedPostCard = card_list.get_child(0)
	var older_card: FeedPostCard = card_list.get_child(1)
	assert_bool(newest_card.visible).is_true()
	assert_bool(older_card.visible).is_false()
	assert_int(feed.get_unread_count()).is_equal(2)

	answered_btn.pressed.emit()
	assert_int(feed.get_filter()).is_equal(Feed.FilterMode.ANSWERED)
	assert_bool(answered_btn.button_pressed).is_true()
	assert_bool(to_check_btn.button_pressed).is_false()
	assert_bool(newest_card.visible).is_false()
	assert_bool(older_card.visible).is_true()
	assert_int(older_card.get_carry_mode()).is_equal(FeedPostCard.CarryMode.ANSWERED)
	assert_int(feed.get_unread_count()).is_equal(2)

	all_btn.pressed.emit()
	assert_int(feed.get_filter()).is_equal(Feed.FilterMode.ALL)
	assert_bool(all_btn.button_pressed).is_true()
	assert_bool(newest_card.visible).is_true()
	assert_bool(older_card.visible).is_true()
	assert_int(card_list.get_child_count()).is_equal(2)
	assert_str(String((card_list.get_child(0) as FeedPostCard).get_post_id())).is_equal("post_002")
	assert_int(feed.get_unread_count()).is_equal(2)

	feed.set_closed_post_ids([&"post_001", &"post_002"])
	to_check_btn.pressed.emit()
	assert_bool(newest_card.visible).is_false()
	assert_bool(older_card.visible).is_false()
	assert_bool(empty_label.visible).is_true()
	assert_str(empty_label.text).is_equal("No posts left to check.")

	feed.set_closed_post_ids([])
	answered_btn.pressed.emit()
	assert_bool(empty_label.visible).is_true()
	assert_str(empty_label.text).is_equal("No answered posts yet.")


func test_set_posts_resync_reapplies_carry_closed_and_filter_state() -> void:
	var feed: Feed = auto_free(FEED_SCENE.instantiate())
	add_child(feed)

	var p1 := _make_feed_post(&"post_001", "Source 1", "First post", 10, 2)
	var p2 := _make_feed_post(&"post_002", "Source 2", "Second post", 20, 4)
	var p3 := _make_feed_post(&"post_003", "Source 3", "Third post", 30, 6)

	feed.set_carried_post_id(&"post_002")
	feed.set_closed_post_ids([&"post_001"])
	feed.set_filter(Feed.FilterMode.TO_CHECK)
	feed.set_posts([p3, p2, p1])

	var card_list: VBoxContainer = feed.get_node("%CardList")
	assert_int(card_list.get_child_count()).is_equal(3)

	var c3: FeedPostCard = card_list.get_child(0)
	var c2: FeedPostCard = card_list.get_child(1)
	var c1: FeedPostCard = card_list.get_child(2)

	assert_int(c3.get_carry_mode()).is_equal(FeedPostCard.CarryMode.AVAILABLE)
	assert_bool(c3.visible).is_true()
	assert_int(c2.get_carry_mode()).is_equal(FeedPostCard.CarryMode.CARRIED)
	assert_bool(c2.visible).is_true()
	assert_int(c1.get_carry_mode()).is_equal(FeedPostCard.CarryMode.ANSWERED)
	assert_bool(c1.visible).is_false()


func test_feed_sync_get_post_returns_landed_post_or_null() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	add_child(feed_sync)

	assert_object(feed_sync.get_post(&"post_010")).is_null()
	(
		feed_sync
		. notify_post_landed(
			{
				"id": "post_010",
				"source": "Town Radio",
				"text": "Water trucks arrive at noon.",
				"posted_at": "10 mins ago",
				"likes": 42,
				"shares": 11,
				"comments": [],
				"landed_at_sec": 3.5,
			}
		)
	)
	var found := feed_sync.get_post(&"post_010")
	assert_object(found).is_not_null()
	assert_str(String(found.id)).is_equal("post_010")
	assert_str(found.source).is_equal("Town Radio")


func _make_comments(count: int) -> Array[CommentResource]:
	var comments: Array[CommentResource] = []
	for index: int in range(count):
		var comment := CommentResource.new()
		comment.commenter = "@commenter_%d" % (index + 1)
		comment.text = "Comment body %d" % (index + 1)
		comments.append(comment)
	return comments


func _make_feed_post(
	post_id: StringName,
	source: String,
	text: String,
	likes: int,
	shares: int,
	comments: Array[CommentResource] = []
) -> FeedPost:
	return FeedPost.new(post_id, source, text, "2 hours ago", likes, 1.0, shares, comments)
