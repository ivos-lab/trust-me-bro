extends GdUnitTestSuite

const FEED_HUD_SCENE := preload("res://gameplay/feed/feed_hud.tscn")
const FEED_POST_CARD_SCENE := preload("res://gameplay/feed/feed_post_card.tscn")


func test_feed_post_card_formats_likes_and_keeps_action_row_hidden() -> void:
	var card: FeedPostCard = auto_free(FEED_POST_CARD_SCENE.instantiate())
	card.set_post(null)
	add_child(card)

	var source_label: Label = card.get_node("%SourceLabel")
	var posted_at_label: Label = card.get_node("%PostedAtLabel")
	var body_label: Label = card.get_node("%BodyLabel")
	var likes_label: Label = card.get_node("%LikesLabel")
	var action_row: HBoxContainer = card.get_node("%ActionRow")

	assert_bool(action_row.visible).is_false()
	assert_str(source_label.text).is_equal("")
	assert_str(posted_at_label.text).is_equal("")
	assert_str(body_label.text).is_equal("")
	assert_str(likes_label.text).is_equal("")

	card.set_post(_make_feed_post(&"post_001", "Source", "Body", 0))
	assert_str(likes_label.text).is_equal("0 likes")

	card.set_post(_make_feed_post(&"post_002", "Source", "Body", 1))
	assert_str(likes_label.text).is_equal("1 like")

	card.set_post(_make_feed_post(&"post_003", "Source", "Body", 1185))
	assert_str(likes_label.text).is_equal("1,185 likes")

	card.set_post(_make_feed_post(&"post_004", "Source", "Body", -5))
	assert_str(likes_label.text).is_equal("0 likes")
	assert_bool(action_row.visible).is_false()

	card.set_post(null)
	assert_str(String(card.get_post_id())).is_equal("")
	assert_str(likes_label.text).is_equal("")


func test_add_post_while_scrolled_down_preserves_scroll_position() -> void:
	var viewport_host: Control = auto_free(Control.new())
	viewport_host.size = Vector2(1280.0, 720.0)
	add_child(viewport_host)

	var feed_hud: FeedHud = auto_free(FEED_HUD_SCENE.instantiate())
	viewport_host.add_child(feed_hud)

	var initial_posts: Array[FeedPost] = []
	for index: int in range(8):
		initial_posts.append(
			_make_feed_post(
				StringName("post_%03d" % (index + 1)),
				"Town Desk %d" % (index + 1),
				"Routine update number %d posted for students to read in the drawer." % (index + 1),
				20 + index
			)
		)
	feed_hud.set_posts(initial_posts)
	feed_hud.open_drawer()

	await get_tree().process_frame
	await get_tree().process_frame

	var feed_scroll: ScrollContainer = feed_hud.get_node("%FeedScroll")
	var card_list: VBoxContainer = feed_hud.get_node("%CardList")
	feed_scroll.scroll_vertical = 150
	var before_scroll := feed_scroll.scroll_vertical
	assert_int(before_scroll).is_greater(0)

	var long_body := (
		"Breaking barangay bulletin with a long multi-line message that forces "
		+ "word wrapping across several lines inside the 496px drawer so the card "
		+ "grows taller than its preview box height before scroll offset adjusts."
	)
	feed_hud.add_post(_make_feed_post(&"post_099", "Lunaria Times", long_body, 1185))

	await get_tree().process_frame
	await get_tree().process_frame

	var new_card: FeedPostCard = card_list.get_child(0)
	var separation: int = card_list.get_theme_constant(&"separation")
	var expected_scroll := before_scroll + ceili(new_card.size.y) + separation

	assert_str(String(new_card.get_post_id())).is_equal("post_099")
	assert_float(new_card.size.y).is_greater(0.0)
	assert_int(feed_scroll.scroll_vertical).is_equal(expected_scroll)


func _make_feed_post(post_id: StringName, source: String, text: String, likes: int) -> FeedPost:
	return FeedPost.new(post_id, source, text, "2 hours ago", likes, 1.0)
