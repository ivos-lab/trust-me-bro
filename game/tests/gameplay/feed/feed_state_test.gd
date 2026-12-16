extends GdUnitTestSuite


func test_add_post_stores_and_retrieves_post() -> void:
	var state := FeedState.new()
	var post := _make_feed_post(&"post_001", "Source A", "Claim A", 0.0)

	var added := state.add_post(post)

	assert_bool(added).is_true()
	assert_int(state.get_post_count()).is_equal(1)
	assert_bool(state.has_post(&"post_001")).is_true()
	assert_object(state.get_post(&"post_001")).is_same(post)
	assert_bool(state.has_post(&"post_999")).is_false()
	assert_object(state.get_post(&"post_999")).is_null()


func test_add_post_rejects_null_empty_id_and_duplicates() -> void:
	var state := FeedState.new()
	var original := _make_feed_post(&"post_001", "Source A", "First body", 0.0)
	var duplicate := _make_feed_post(&"post_001", "Source B", "Duplicate body", 5.0)
	var empty_id := _make_feed_post(&"", "Source C", "No id", 1.0)
	var blank_id := _make_feed_post(&"   ", "Source D", "Blank id", 2.0)

	assert_bool(state.add_post(null)).is_false()
	assert_bool(state.add_post(empty_id)).is_false()
	assert_bool(state.add_post(blank_id)).is_false()
	assert_bool(state.add_post(original)).is_true()
	assert_bool(state.add_post(duplicate)).is_false()

	assert_int(state.get_post_count()).is_equal(1)
	assert_str(state.get_post(&"post_001").text).is_equal("First body")


func test_get_posts_newest_first_returns_reverse_landed_order_copy() -> void:
	var state := FeedState.new()
	var first := _make_feed_post(&"post_001", "S1", "T1", 0.0)
	var second := _make_feed_post(&"post_002", "S2", "T2", 1.2)
	var third := _make_feed_post(&"post_003", "S3", "T3", 15.0)
	state.add_post(first)
	state.add_post(second)
	state.add_post(third)

	var posts := state.get_posts_newest_first()

	assert_int(posts.size()).is_equal(3)
	assert_str(String(posts[0].id)).is_equal("post_003")
	assert_str(String(posts[1].id)).is_equal("post_002")
	assert_str(String(posts[2].id)).is_equal("post_001")

	posts.clear()
	assert_int(state.get_post_count()).is_equal(3)


func test_build_post_options_marks_saved_ids_in_newest_first_order() -> void:
	var state := FeedState.new()
	state.add_post(_make_feed_post(&"post_001", "S1", "T1", 0.0))
	state.add_post(_make_feed_post(&"post_002", "S2", "T2", 1.0))
	state.add_post(_make_feed_post(&"post_003", "S3", "T3", 2.0))

	var saved_ids: Array[StringName] = [&"post_001", &"post_003"]
	var options := state.build_post_options(saved_ids)

	assert_int(options.size()).is_equal(3)
	assert_str(String(options[0].post_id)).is_equal("post_003")
	assert_str(options[0].label).is_equal('S3: "T3"')
	assert_bool(options[0].is_saved).is_true()

	assert_str(String(options[1].post_id)).is_equal("post_002")
	assert_bool(options[1].is_saved).is_false()

	assert_str(String(options[2].post_id)).is_equal("post_001")
	assert_bool(options[2].is_saved).is_true()


func test_build_post_options_defaults_all_unsaved() -> void:
	var state := FeedState.new()
	state.add_post(_make_feed_post(&"post_001", "S1", "T1", 0.0))

	var options := state.build_post_options()

	assert_int(options.size()).is_equal(1)
	assert_bool(options[0].is_saved).is_false()


func test_clear_empties_state_and_allows_readding_id() -> void:
	var state := FeedState.new()
	var post := _make_feed_post(&"post_001", "S1", "T1", 0.0)
	state.add_post(post)

	state.clear()

	assert_int(state.get_post_count()).is_equal(0)
	assert_bool(state.has_post(&"post_001")).is_false()
	assert_object(state.get_post(&"post_001")).is_null()
	assert_int(state.get_posts_newest_first().size()).is_equal(0)
	assert_bool(state.add_post(post)).is_true()


func _make_feed_post(
	post_id: StringName, source: String, text: String, landed_at: float
) -> FeedPost:
	return FeedPost.new(post_id, source, text, "1h ago", 10, landed_at)
