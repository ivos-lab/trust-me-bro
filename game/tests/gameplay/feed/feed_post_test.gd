extends GdUnitTestSuite

const TEST_ID := &"post_001"
const TEST_SOURCE := "Lunaria Times"
const TEST_TEXT := "Classes are suspended tomorrow due to heavy rain."
const TEST_POSTED_AT := "2 hours ago"
const TEST_LIKES := 142
const TEST_LANDED_AT := 18.5


func test_from_resource_copies_public_fields_and_excludes_factuality() -> void:
	var resource := _make_post_resource(TEST_ID)
	resource.factuality = PostResource.Factuality.FALSE

	var feed_post := FeedPost.from_resource(resource, TEST_LANDED_AT)

	assert_object(feed_post).is_not_null()
	assert_str(String(feed_post.id)).is_equal(String(TEST_ID))
	assert_str(feed_post.source).is_equal(TEST_SOURCE)
	assert_str(feed_post.text).is_equal(TEST_TEXT)
	assert_str(feed_post.posted_at).is_equal(TEST_POSTED_AT)
	assert_int(feed_post.likes).is_equal(TEST_LIKES)
	assert_float(feed_post.landed_at_sec).is_equal_approx(TEST_LANDED_AT, 0.001)
	assert_bool("factuality" in feed_post).is_false()
	assert_bool(feed_post.to_dict().has("factuality")).is_false()


func test_from_resource_null_or_empty_id_returns_null() -> void:
	var missing_id := _make_post_resource(&"")
	var blank_id := _make_post_resource(&"   ")

	assert_object(FeedPost.from_resource(null, 0.0)).is_null()
	assert_object(FeedPost.from_resource(missing_id, 0.0)).is_null()
	assert_object(FeedPost.from_resource(blank_id, 0.0)).is_null()


func test_to_dict_and_from_dict_round_trip() -> void:
	var original := (
		FeedPost
		. new(
			TEST_ID,
			TEST_SOURCE,
			TEST_TEXT,
			TEST_POSTED_AT,
			TEST_LIKES,
			TEST_LANDED_AT,
		)
	)

	var data := original.to_dict()
	var restored := FeedPost.from_dict(data)

	assert_int(data.size()).is_equal(6)
	assert_bool(data["id"] is String).is_true()
	assert_object(restored).is_not_null()
	assert_str(String(restored.id)).is_equal(String(TEST_ID))
	assert_str(restored.source).is_equal(TEST_SOURCE)
	assert_str(restored.text).is_equal(TEST_TEXT)
	assert_str(restored.posted_at).is_equal(TEST_POSTED_AT)
	assert_int(restored.likes).is_equal(TEST_LIKES)
	assert_float(restored.landed_at_sec).is_equal_approx(TEST_LANDED_AT, 0.001)


func test_from_dict_coerces_numeric_types_and_string_name_id() -> void:
	var data := {
		"id": TEST_ID,
		"source": TEST_SOURCE,
		"text": TEST_TEXT,
		"posted_at": TEST_POSTED_AT,
		"likes": 42.0,
		"landed_at_sec": 12,
	}

	var post := FeedPost.from_dict(data)

	assert_object(post).is_not_null()
	assert_str(String(post.id)).is_equal(String(TEST_ID))
	assert_int(post.likes).is_equal(42)
	assert_float(post.landed_at_sec).is_equal_approx(12.0, 0.001)


func test_from_dict_ignores_unknown_and_private_keys() -> void:
	var data := _make_valid_dict()
	data["factuality"] = PostResource.Factuality.FALSE
	data["segment"] = SituationSegmentResource.Segment.WHO
	data["owner_player_id"] = "peer_2"
	data["checked_by"] = ["peer_3"]

	var post := FeedPost.from_dict(data)

	assert_object(post).is_not_null()
	assert_bool("factuality" in post).is_false()
	assert_bool("owner_player_id" in post).is_false()
	assert_bool("checked_by" in post).is_false()

	var exported := post.to_dict()
	assert_int(exported.size()).is_equal(6)
	assert_bool(exported.has("factuality")).is_false()
	assert_bool(exported.has("segment")).is_false()
	assert_bool(exported.has("owner_player_id")).is_false()
	assert_bool(exported.has("checked_by")).is_false()


func test_from_dict_missing_required_key_returns_null(
	missing_key: String,
	_test_parameters := [
		["id"],
		["source"],
		["text"],
		["posted_at"],
		["likes"],
		["landed_at_sec"],
	]
) -> void:
	var data := _make_valid_dict()
	data.erase(missing_key)

	assert_object(FeedPost.from_dict(data)).append_failure_message(missing_key).is_null()


func test_from_dict_invalid_field_values_return_null(
	case_name: String,
	field_name: String,
	bad_value: Variant,
	_test_parameters := [
		["empty id", "id", ""],
		["whitespace id", "id", "   "],
		["numeric id", "id", 123],
		["null source", "source", null],
		["numeric text", "text", 99],
		["bool posted_at", "posted_at", true],
		["string likes", "likes", "10"],
		["bool likes", "likes", true],
		["nan likes", "likes", NAN],
		["inf landed_at_sec", "landed_at_sec", INF],
		["string landed_at_sec", "landed_at_sec", "5.0"],
	]
) -> void:
	var data := _make_valid_dict()
	data[field_name] = bad_value

	assert_object(FeedPost.from_dict(data)).append_failure_message(case_name).is_null()


func test_to_post_option_formats_label_and_saved_flag() -> void:
	var post := (
		FeedPost
		. new(
			TEST_ID,
			TEST_SOURCE,
			TEST_TEXT,
			TEST_POSTED_AT,
			TEST_LIKES,
			TEST_LANDED_AT,
		)
	)

	var unsaved := post.to_post_option()
	var saved := post.to_post_option(true)

	assert_str(String(unsaved.post_id)).is_equal(String(TEST_ID))
	assert_str(unsaved.label).is_equal('%s: "%s"' % [TEST_SOURCE, TEST_TEXT])
	assert_bool(unsaved.is_saved).is_false()
	assert_bool(saved.is_saved).is_true()


func _make_valid_dict() -> Dictionary:
	return {
		"id": String(TEST_ID),
		"source": TEST_SOURCE,
		"text": TEST_TEXT,
		"posted_at": TEST_POSTED_AT,
		"likes": TEST_LIKES,
		"landed_at_sec": TEST_LANDED_AT,
	}


func _make_post_resource(post_id: StringName) -> PostResource:
	var resource := PostResource.new()
	resource.id = post_id
	resource.source = TEST_SOURCE
	resource.text = TEST_TEXT
	resource.posted_at = TEST_POSTED_AT
	resource.likes = TEST_LIKES
	resource.factuality = PostResource.Factuality.TRUE
	return resource
