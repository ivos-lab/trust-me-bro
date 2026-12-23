extends GdUnitTestSuite

const TEST_ID := &"post_001"
const TEST_SOURCE := "Lunaria Times"
const TEST_TEXT := "Classes are suspended tomorrow due to heavy rain."
const TEST_POSTED_AT := "2 hours ago"
const TEST_LIKES := 142
const TEST_SHARES := 37
const TEST_LANDED_AT := 18.5


func test_from_resource_copies_public_fields_with_shares_and_comments_without_factuality() -> void:
	var resource := _make_post_resource(TEST_ID)
	resource.factuality = PostResource.Factuality.FALSE

	var feed_post := FeedPost.from_resource(resource, TEST_LANDED_AT)

	assert_object(feed_post).is_not_null()
	assert_str(String(feed_post.id)).is_equal(String(TEST_ID))
	assert_str(feed_post.source).is_equal(TEST_SOURCE)
	assert_str(feed_post.text).is_equal(TEST_TEXT)
	assert_str(feed_post.posted_at).is_equal(TEST_POSTED_AT)
	assert_int(feed_post.likes).is_equal(TEST_LIKES)
	assert_int(feed_post.shares).is_equal(TEST_SHARES)
	assert_float(feed_post.landed_at_sec).is_equal_approx(TEST_LANDED_AT, 0.001)
	assert_int(feed_post.comments.size()).is_equal(2)
	assert_str(feed_post.comments[0].commenter).is_equal("@karaoke_kim")
	assert_str(feed_post.comments[0].text).is_equal("Checking the bulletin now.")

	# FeedPost clones comments so mutating the source resource never mutates landed posts.
	resource.comments[0].text = "MUTATED"
	assert_str(feed_post.comments[0].text).is_equal("Checking the bulletin now.")
	assert_bool("factuality" in feed_post).is_false()
	assert_bool(feed_post.to_dict().has("factuality")).is_false()

	assert_object(FeedPost.from_resource(null, 0.0)).is_null()
	assert_object(FeedPost.from_resource(_make_post_resource(&"  "), 0.0)).is_null()


func test_rpc_dict_round_trip_with_comments_rejects_malformed_and_strips_private_keys() -> void:
	var original := FeedPost.from_resource(_make_post_resource(TEST_ID), TEST_LANDED_AT)
	var data := original.to_dict()
	data["factuality"] = PostResource.Factuality.FALSE
	data["segment"] = SituationSegmentResource.Segment.WHO
	data["owner_player_id"] = "peer_2"

	var restored := FeedPost.from_dict(data)

	assert_object(restored).is_not_null()
	assert_str(String(restored.id)).is_equal(String(TEST_ID))
	assert_int(restored.likes).is_equal(TEST_LIKES)
	assert_int(restored.shares).is_equal(TEST_SHARES)
	assert_int(restored.comments.size()).is_equal(2)
	assert_str(restored.comments[1].commenter).is_equal("@doc_ella")
	assert_str(restored.comments[1].text).is_equal("Wait for the official update.")
	assert_bool("factuality" in restored).is_false()
	assert_bool("owner_player_id" in restored).is_false()

	var exported := restored.to_dict()
	assert_int(exported.size()).is_equal(8)
	assert_bool(exported.has("factuality")).is_false()
	assert_bool(exported.has("segment")).is_false()
	assert_bool(exported.has("owner_player_id")).is_false()

	var missing_shares := original.to_dict()
	missing_shares.erase("shares")
	assert_object(FeedPost.from_dict(missing_shares)).is_null()

	var nan_shares := original.to_dict()
	nan_shares["shares"] = NAN
	assert_object(FeedPost.from_dict(nan_shares)).is_null()

	var bad_comments_type := original.to_dict()
	bad_comments_type["comments"] = "not_an_array"
	assert_object(FeedPost.from_dict(bad_comments_type)).is_null()

	var blank_commenter := original.to_dict()
	blank_commenter["comments"] = [{"commenter": "   ", "text": "Hello"}]
	assert_object(FeedPost.from_dict(blank_commenter)).is_null()

	var blank_id := original.to_dict()
	blank_id["id"] = "   "
	assert_object(FeedPost.from_dict(blank_id)).is_null()


func test_to_post_option_formats_label_and_saved_flag() -> void:
	var post := FeedPost.from_resource(_make_post_resource(TEST_ID), TEST_LANDED_AT)

	var unsaved := post.to_post_option()
	var saved := post.to_post_option(true)

	assert_str(String(unsaved.post_id)).is_equal(String(TEST_ID))
	assert_str(unsaved.label).is_equal('%s: "%s"' % [TEST_SOURCE, TEST_TEXT])
	assert_bool(unsaved.is_saved).is_false()
	assert_bool(saved.is_saved).is_true()


func _make_post_resource(post_id: StringName) -> PostResource:
	var resource := PostResource.new()
	resource.id = post_id
	resource.source = TEST_SOURCE
	resource.text = TEST_TEXT
	resource.posted_at = TEST_POSTED_AT
	resource.likes = TEST_LIKES
	resource.shares = TEST_SHARES
	resource.factuality = PostResource.Factuality.TRUE
	var first_comment := CommentResource.new()
	first_comment.commenter = "@karaoke_kim"
	first_comment.text = "Checking the bulletin now."
	var second_comment := CommentResource.new()
	second_comment.commenter = "@doc_ella"
	second_comment.text = "Wait for the official update."
	resource.comments = [first_comment, second_comment]
	return resource
