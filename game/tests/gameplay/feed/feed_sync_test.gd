extends GdUnitTestSuite

const FEED_HUD_SCENE := preload("res://gameplay/feed/feed_hud.tscn")
const MATCH_SCENE := preload("res://gameplay/match/match.tscn")


func test_setup_host_start_pause_and_resume_schedule_posts() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	add_child(feed_sync)

	var reset_events: Array[bool] = []
	var landed_posts: Array[FeedPost] = []
	var on_reset := func() -> void: reset_events.append(true)
	var on_landed := func(post: FeedPost) -> void: landed_posts.append(post)
	feed_sync.feed_reset.connect(on_reset)
	feed_sync.post_landed.connect(on_landed)

	feed_sync.setup_host(_make_pool(6), _empty_peers)
	assert_int(reset_events.size()).is_equal(1)
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(0)

	feed_sync.start_feed()
	assert_int(landed_posts.size()).is_equal(1)
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(1)

	# Repeated start_feed() is idempotent.
	feed_sync.start_feed()
	assert_int(landed_posts.size()).is_equal(1)

	# Pausing stops _process() from landing additional posts.
	feed_sync.pause_feed()
	feed_sync._process(30.0)
	feed_sync._process(30.0)
	assert_int(landed_posts.size()).is_equal(1)

	# Resuming lets _process() drain the remaining pool without duplicates.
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


func test_land_post_injects_public_post_and_rejects_duplicates() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	add_child(feed_sync)

	var fake_post := _make_post(&"fake_001", "Rumor Page", "Secret fake claim")
	fake_post.factuality = PostResource.Factuality.FALSE

	# Host-only choke-point does nothing before setup_host().
	assert_object(feed_sync.land_post(fake_post)).is_null()

	feed_sync.setup_host([], _empty_peers)
	var emitted: Array[FeedPost] = []
	var on_landed := func(post: FeedPost) -> void: emitted.append(post)
	feed_sync.post_landed.connect(on_landed)

	var landed := feed_sync.land_post(fake_post)
	assert_object(landed).is_not_null()
	assert_str(String(landed.id)).is_equal("fake_001")
	assert_bool("factuality" in landed).is_false()
	assert_bool(landed.to_dict().has("factuality")).is_false()
	assert_int(emitted.size()).is_equal(1)
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(1)

	# Duplicate IDs and invalid resources are ignored.
	assert_object(feed_sync.land_post(fake_post)).is_null()
	assert_object(feed_sync.land_post(null)).is_null()
	assert_object(feed_sync.land_post(_make_post(&"", "S", "T"))).is_null()
	assert_int(emitted.size()).is_equal(1)
	feed_sync.post_landed.disconnect(on_landed)


func test_notify_post_landed_strips_factuality_and_ignores_duplicates_or_invalid() -> void:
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
	assert_str(stored[0].source).is_equal("Town Radio")
	assert_bool("factuality" in stored[0]).is_false()
	assert_bool(stored[0].to_dict().has("factuality")).is_false()
	assert_bool(stored[0].to_dict().has("segment")).is_false()

	# Duplicate post ID is ignored without re-emitting.
	var duplicate_dict := valid_dict.duplicate()
	duplicate_dict["text"] = "Overwritten text"
	feed_sync.notify_post_landed(duplicate_dict)
	assert_int(emitted.size()).is_equal(1)
	assert_str(feed_sync.get_posts_newest_first()[0].text).is_equal("Water trucks arrive at noon.")

	# Invalid dictionaries are ignored cleanly.
	var blank_id_dict := {
		"id": "   ",
		"source": "S",
		"text": "T",
		"posted_at": "now",
		"likes": 1,
		"landed_at_sec": 0.0,
	}
	var bad_likes_dict := {
		"id": "post_003",
		"source": "S",
		"text": "T",
		"posted_at": "now",
		"likes": "not_an_int",
		"landed_at_sec": 0.0,
	}
	var nan_time_dict := {
		"id": "post_004",
		"source": "S",
		"text": "T",
		"posted_at": "now",
		"likes": 1,
		"landed_at_sec": NAN,
	}
	feed_sync.notify_post_landed({})
	feed_sync.notify_post_landed({"id": "post_002"})
	feed_sync.notify_post_landed(blank_id_dict)
	feed_sync.notify_post_landed(bad_likes_dict)
	feed_sync.notify_post_landed(nan_time_dict)
	assert_int(emitted.size()).is_equal(1)
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(1)
	feed_sync.post_landed.disconnect(on_landed)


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


func test_feed_hud_integration_tracks_unread_and_newest_first_order() -> void:
	var feed_sync: FeedSync = auto_free(FeedSync.new())
	var feed_hud: FeedHud = auto_free(FEED_HUD_SCENE.instantiate())
	add_child(feed_sync)
	add_child(feed_hud)

	feed_sync.post_landed.connect(feed_hud.add_post)
	feed_hud.set_posts(feed_sync.get_posts_newest_first())
	feed_sync.setup_host([], _empty_peers)

	assert_bool(feed_hud.is_drawer_open()).is_false()
	assert_int(feed_hud.get_unread_count()).is_equal(0)

	feed_sync.land_post(_make_post(&"post_001", "Source 1", "First post"))
	feed_sync.land_post(_make_post(&"post_002", "Source 2", "Second post"))

	assert_int(feed_hud.get_unread_count()).is_equal(2)

	feed_hud.open_drawer()
	assert_bool(feed_hud.is_drawer_open()).is_true()
	assert_int(feed_hud.get_unread_count()).is_equal(0)

	feed_sync.land_post(_make_post(&"post_003", "Source 3", "Third post"))
	assert_int(feed_hud.get_unread_count()).is_equal(0)

	var card_list: VBoxContainer = feed_hud.get_node("%CardList")
	assert_int(card_list.get_child_count()).is_equal(3)
	var first_card: FeedPostCard = card_list.get_child(0)
	var second_card: FeedPostCard = card_list.get_child(1)
	var third_card: FeedPostCard = card_list.get_child(2)
	assert_str(String(first_card.get_post_id())).is_equal("post_003")
	assert_str(String(second_card.get_post_id())).is_equal("post_002")
	assert_str(String(third_card.get_post_id())).is_equal("post_001")


func test_match_mounts_feed_sync_and_wires_feed_hud() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	add_child(match_scene)

	var feed_sync: FeedSync = match_scene.get_node("FeedSync")
	var feed_hud: FeedHud = match_scene.get_node("HUD/FeedHud")

	assert_object(feed_sync).is_not_null()
	assert_object(feed_hud).is_not_null()
	assert_object(match_scene.get_node("%FeedSync")).is_same(feed_sync)
	assert_object(match_scene.get_node("%FeedHud")).is_same(feed_hud)

	var post_dict := {
		"id": "post_010",
		"source": "Barangay Desk",
		"text": "Clinic opens at 8 AM.",
		"posted_at": "5 mins ago",
		"likes": 19,
		"landed_at_sec": 1.0,
	}
	feed_sync.notify_post_landed(post_dict)

	assert_int(feed_hud.get_unread_count()).is_equal(1)
	var card_list: VBoxContainer = feed_hud.get_node("%CardList")
	assert_int(card_list.get_child_count()).is_equal(1)
	var first_card: FeedPostCard = card_list.get_child(0)
	assert_str(String(first_card.get_post_id())).is_equal("post_010")


func test_match_set_match_time_pauses_and_resumes_feed() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	add_child(match_scene)

	var feed_sync: FeedSync = match_scene.get_node("%FeedSync")
	feed_sync.setup_host(_make_pool(6), _empty_peers)
	feed_sync.start_feed()
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(1)

	match_scene.set_match_time(180, true)
	feed_sync._process(30.0)
	feed_sync._process(30.0)
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(1)

	match_scene.set_match_time(180, false)
	for _step: int in range(60):
		feed_sync._process(2.0)
	assert_int(feed_sync.get_posts_newest_first().size()).is_equal(6)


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
	post.factuality = PostResource.Factuality.TRUE
	return post
