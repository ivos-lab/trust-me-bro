extends GdUnitTestSuite

const MATCH_SCENE := preload("res://gameplay/match/match.tscn")


func test_host_lifecycle_and_match_time_pause_resume() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	add_child(match_scene)

	var feed_sync: FeedSync = match_scene.get_node("%FeedSync")
	var reset_events: Array[bool] = []
	var landed_posts: Array[FeedPost] = []
	var on_reset := func() -> void: reset_events.append(true)
	var on_landed := func(post: FeedPost) -> void: landed_posts.append(post)
	feed_sync.feed_reset.connect(on_reset)
	feed_sync.post_landed.connect(on_landed)

	feed_sync.setup_host(_make_pool(6), _empty_peers)
	assert_int(reset_events.size()).is_equal(1)

	feed_sync.start_feed()
	feed_sync.start_feed()
	assert_int(landed_posts.size()).is_equal(1)

	match_scene.set_match_time(180, true)
	feed_sync._process(30.0)
	feed_sync._process(30.0)
	assert_int(landed_posts.size()).is_equal(1)

	match_scene.set_match_time(180, false)
	# Repeated unpaused clock ticks must not undo a separate pause.
	feed_sync.pause_feed()
	match_scene.set_match_time(179, false)
	feed_sync._process(30.0)
	assert_int(landed_posts.size()).is_equal(1)

	feed_sync.resume_feed()
	for _step: int in range(60):
		feed_sync._process(2.0)

	assert_int(landed_posts.size()).is_equal(6)
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(6)
	feed_sync.feed_reset.disconnect(on_reset)
	feed_sync.post_landed.disconnect(on_landed)


func test_host_methods_stop_when_no_longer_host() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	add_child(feed_sync)

	# Without an injected test peer provider, FeedSync checks NetworkManager.is_host() (false here).
	feed_sync.setup_host(_make_pool(4))
	feed_sync.start_feed()
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(0)

	# Even if the scheduler was already running before host step-down, _process() must not tick it.
	feed_sync._scheduler.start()
	feed_sync._process(30.0)
	var manual_post := feed_sync.land_post(_make_post(&"fake_002", "Rumor", "Should not land"))

	assert_object(manual_post).is_null()
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(0)


func test_notify_post_landed_syncs_comments_strips_factuality_and_dedupes() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	add_child(feed_sync)

	var emitted: Array[FeedPost] = []
	var on_landed := func(post: FeedPost) -> void: emitted.append(post)
	feed_sync.post_landed.connect(on_landed)

	var valid_dict := {
		"id": "post_001",
		"source": "Town Radio",
		"text": "Water trucks arrive at noon.",
		"posted_at": "10 mins ago",
		"likes": 42,
		"shares": 11,
		"comments": [{"commenter": "@karaoke_kim", "text": "Confirmed at the plaza."}],
		"landed_at_sec": 3.5,
		"factuality": 1,
		"segment": "when",
		"extra_key": "ignored",
	}
	feed_sync.notify_post_landed(valid_dict)

	assert_int(emitted.size()).is_equal(1)
	var stored := feed_sync.get_posts_newest_first()
	assert_int(stored.size()).is_equal(1)
	assert_str(String(stored[0].id)).is_equal("post_001")
	assert_int(stored[0].shares).is_equal(11)
	assert_int(stored[0].comments.size()).is_equal(1)
	assert_str(stored[0].comments[0].commenter).is_equal("@karaoke_kim")
	assert_bool("factuality" in stored[0]).is_false()
	assert_bool(stored[0].to_dict().has("factuality")).is_false()
	assert_bool(stored[0].to_dict().has("segment")).is_false()

	# Duplicate post ID and malformed payloads are ignored cleanly.
	var duplicate_dict := valid_dict.duplicate(true)
	duplicate_dict["text"] = "Overwritten text"
	feed_sync.notify_post_landed(duplicate_dict)
	feed_sync.notify_post_landed({})
	feed_sync.notify_post_landed({"id": "post_002"})
	assert_int(emitted.size()).is_equal(1)
	assert_str(feed_sync.get_posts_newest_first()[0].text).is_equal("Water trucks arrive at noon.")
	feed_sync.post_landed.disconnect(on_landed)


func test_sync_feed_replaces_posts_in_host_order_without_factuality() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	add_child(feed_sync)

	var reset_events: Array[bool] = []
	var on_reset := func() -> void: reset_events.append(true)
	feed_sync.feed_reset.connect(on_reset)

	(
		feed_sync
		. notify_post_landed(
			{
				"id": "post_stale",
				"source": "Old",
				"text": "Stale post",
				"posted_at": "1h ago",
				"likes": 1,
				"shares": 0,
				"comments": [],
				"landed_at_sec": 0.0,
			}
		)
	)
	var payload: Array = [
		{
			"id": "post_001",
			"source": "Town Radio",
			"text": "First landed",
			"posted_at": "20 mins ago",
			"likes": 10,
			"shares": 2,
			"comments": [{"commenter": "@ana", "text": "Noted."}],
			"landed_at_sec": 0.0,
			"factuality": 0,
		},
		{"id": "bad_payload"},
		{
			"id": "post_002",
			"source": "Barangay Desk",
			"text": "Second landed",
			"posted_at": "5 mins ago",
			"likes": 25,
			"shares": 6,
			"comments": [],
			"landed_at_sec": 18.0,
			"factuality": 1,
		},
	]
	feed_sync.sync_feed(payload)

	assert_int(reset_events.size()).is_equal(1)
	var posts := feed_sync.get_posts_newest_first()
	assert_int(posts.size()).is_equal(2)
	assert_str(String(posts[0].id)).is_equal("post_002")
	assert_str(String(posts[1].id)).is_equal("post_001")
	assert_bool(posts[0].to_dict().has("factuality")).is_false()
	assert_bool(posts[1].to_dict().has("factuality")).is_false()
	feed_sync.feed_reset.disconnect(on_reset)


func test_take_over_host_excludes_landed_posts_and_preserves_pause_and_elapsed() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	add_child(feed_sync)

	var pool := _make_pool(4)
	feed_sync.notify_post_landed(FeedPost.from_resource(pool[0], 0.0).to_dict())
	feed_sync.notify_post_landed(FeedPost.from_resource(pool[1], 16.0).to_dict())

	feed_sync.take_over_host(pool, 45.0, true, _empty_peers)

	# Stays paused while a meeting is active and keeps already-landed posts intact.
	feed_sync._process(30.0)
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(2)

	feed_sync.resume_feed()
	for _step: int in range(30):
		feed_sync._process(2.0)

	var posts := feed_sync.get_posts_newest_first()
	assert_int(posts.size()).is_equal(4)
	var seen: Dictionary[StringName, bool] = {}
	for post: FeedPost in posts:
		assert_bool(seen.has(post.id)).is_false()
		seen[post.id] = true
		if post.id == &"post_003" or post.id == &"post_004":
			assert_float(post.landed_at_sec).is_greater_equal(45.0)


func test_build_post_options_marks_saved_ids_newest_first() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	add_child(feed_sync)
	feed_sync.setup_host([], _empty_peers)

	feed_sync.land_post(_make_post(&"post_001", "Source A", "Claim A"))
	feed_sync.land_post(_make_post(&"post_002", "Source B", "Claim B"))
	feed_sync.land_post(_make_post(&"post_003", "Source C", "Claim C"))

	var saved_ids: Array[StringName] = [&"post_001", &"post_003"]
	var options := feed_sync.build_post_options(saved_ids)

	assert_int(options.size()).is_equal(3)
	assert_str(String(options[0].post_id)).is_equal("post_003")
	assert_str(options[0].label).is_equal('Source C: "Claim C"')
	assert_bool(options[0].is_saved).is_true()

	assert_str(String(options[1].post_id)).is_equal("post_002")
	assert_bool(options[1].is_saved).is_false()

	assert_str(String(options[2].post_id)).is_equal("post_001")
	assert_bool(options[2].is_saved).is_true()


func test_match_mounts_feed_sync_and_wires_feed_ui() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	add_child(match_scene)

	var feed_sync: FeedSync = match_scene.get_node("FeedSync")
	var feed: Feed = match_scene.get_node("HUD/Feed")

	assert_object(feed_sync).is_not_null()
	assert_object(feed).is_not_null()
	assert_object(match_scene.get_node("%FeedSync")).is_same(feed_sync)
	assert_object(match_scene.get_node("%Feed")).is_same(feed)

	var post_dict := {
		"id": "post_010",
		"source": "Barangay Desk",
		"text": "Clinic opens at 8 AM.",
		"posted_at": "5 mins ago",
		"likes": 19,
		"shares": 7,
		"comments": [{"commenter": "@nurse_pat", "text": "Bring your ID."}],
		"landed_at_sec": 1.0,
	}
	feed_sync.notify_post_landed(post_dict)

	assert_int(feed.get_unread_count()).is_equal(1)
	var card_list: VBoxContainer = feed.get_node("%CardList")
	assert_int(card_list.get_child_count()).is_equal(1)
	var first_card: FeedPostCard = card_list.get_child(0)
	assert_str(String(first_card.get_post_id())).is_equal("post_010")


func _empty_peers() -> Array[int]:
	return []


func _make_pool(count: int) -> Array[PostResource]:
	var posts: Array[PostResource] = []
	for index: int in range(count):
		var post_id := StringName("post_%03d" % (index + 1))
		posts.append(_make_post(post_id, "Source %d" % (index + 1), "Body %d" % (index + 1)))
	return posts


func _make_post(post_id: StringName, source: String, text: String) -> PostResource:
	var post := PostResource.new()
	post.id = post_id
	post.source = source
	post.text = text
	post.posted_at = "1 hour ago"
	post.likes = 12
	post.shares = 3
	post.factuality = PostResource.Factuality.TRUE
	return post
