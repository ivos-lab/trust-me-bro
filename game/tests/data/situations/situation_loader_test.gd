extends GdUnitTestSuite

## Tests for SituationLoader validation and safe client post serialization.

const VIRUS_TOPIC := &"virus"
const VIRUS_DIR := "res://data/situations/resources/virus/"
const EXPECTED_POST_COUNT := 150


func test_validate_situation_complete_situation_passes() -> void:
	var situation: SituationResource = _create_situation()

	assert_str(SituationLoader.validate_situation(situation)).is_empty()


func test_validate_situation_negative_shares_names_the_field() -> void:
	var situation: SituationResource = _create_situation()
	situation.posts[0].shares = -1

	var problem: String = SituationLoader.validate_situation(situation)

	assert_str(problem).is_equal("posts[0].shares is negative")


func test_validate_situation_checks_comment_count(
	case_name: String,
	comment_count: int,
	expected_problem: String,
	_test_parameters := [
		["no comments", 0, "posts[0].comments has 0 items, expected 3 to 5"],
		["one below minimum", 2, "posts[0].comments has 2 items, expected 3 to 5"],
		["minimum", 3, ""],
		["maximum", 5, ""],
		["one above maximum", 6, "posts[0].comments has 6 items, expected 3 to 5"],
	]
) -> void:
	var situation: SituationResource = _create_situation(comment_count)

	var problem: String = SituationLoader.validate_situation(situation)

	assert_str(problem).append_failure_message(case_name).is_equal(expected_problem)


func test_validate_situation_blank_comment_field_names_the_field(
	case_name: String,
	commenter: String,
	text: String,
	expected_problem: String,
	_test_parameters := [
		["empty commenter", "", "Hello", "posts[0].comments[1].commenter is empty"],
		["spaces-only commenter", "   ", "Hello", "posts[0].comments[1].commenter is empty"],
		["empty text", "@ana", "", "posts[0].comments[1].text is empty"],
		["spaces-only text", "@ana", "   ", "posts[0].comments[1].text is empty"],
	]
) -> void:
	var situation: SituationResource = _create_situation()
	situation.posts[0].comments[1].commenter = commenter
	situation.posts[0].comments[1].text = text

	var problem: String = SituationLoader.validate_situation(situation)

	assert_str(problem).append_failure_message(case_name).is_equal(expected_problem)


func test_validate_situation_missing_comment_names_its_position() -> void:
	var situation: SituationResource = _create_situation()
	situation.posts[0].comments[2] = null

	var problem: String = SituationLoader.validate_situation(situation)

	assert_str(problem).is_equal("posts[0].comments[2] is missing")


func test_validate_situation_every_virus_file_passes() -> void:
	var situation_ids: Array[StringName] = SituationLoader.list_situation_ids(VIRUS_TOPIC)
	assert_array(situation_ids).is_not_empty()

	for situation_id: StringName in situation_ids:
		var situation: SituationResource = load(VIRUS_DIR + situation_id + ".tres")
		var problem: String = SituationLoader.validate_situation(situation)
		assert_str(problem).append_failure_message(situation_id).is_empty()


func test_load_situation_assigns_deterministic_unique_post_ids() -> void:
	var situation: SituationResource = SituationLoader.load_situation(VIRUS_TOPIC)

	assert_object(situation).is_not_null()
	assert_int(situation.posts.size()).is_equal(EXPECTED_POST_COUNT)

	var seen_ids: Dictionary[StringName, bool] = {}
	for i: int in range(situation.posts.size()):
		var post: PostResource = situation.posts[i]
		var expected_id := StringName("post_%03d" % (i + 1))
		assert_str(String(post.id)).is_equal(String(expected_id))
		assert_bool(seen_ids.has(post.id)).is_false()
		seen_ids[post.id] = true


func test_load_situation_returns_isolated_duplicates() -> void:
	var first: SituationResource = SituationLoader.load_situation(VIRUS_TOPIC)
	assert_object(first).is_not_null()

	var original_claim: String = first.claim
	var original_first_text: String = first.posts[0].text
	var cached_match: SituationResource = _find_cached_situation_by_claim(original_claim)
	assert_object(cached_match).is_not_null()

	# Mutate the first duplicate's claim, array, and post fields.
	first.claim = "MUTATED_CLAIM"
	first.posts[0].text = "MUTATED_TEXT"
	first.posts[0].id = &"mutated_id"
	first.posts.pop_back()

	# Cached resource must stay untouched (including empty post.id on disk).
	assert_str(cached_match.claim).is_equal(original_claim)
	assert_int(cached_match.posts.size()).is_equal(EXPECTED_POST_COUNT)
	assert_str(cached_match.posts[0].text).is_equal(original_first_text)
	assert_bool(cached_match.posts[0].id.is_empty()).is_true()

	# A fresh load must not see any mutation from the first duplicate.
	var second: SituationResource = SituationLoader.load_situation(VIRUS_TOPIC)
	assert_object(second).is_not_null()
	assert_int(second.posts.size()).is_equal(EXPECTED_POST_COUNT)
	assert_str(second.claim).is_not_equal("MUTATED_CLAIM")
	assert_str(second.posts[0].text).is_not_equal("MUTATED_TEXT")
	assert_str(String(second.posts[0].id)).is_equal("post_001")


func test_to_safe_post_has_shares_and_comments_but_no_factuality() -> void:
	var post: PostResource = _create_situation().posts[0]

	var safe_post: Dictionary = SituationLoader.to_safe_post(post)

	assert_int(safe_post["shares"]).is_equal(post.shares)
	assert_array(safe_post["comments"]).has_size(post.comments.size())
	assert_dict(safe_post["comments"][0]).is_equal(
		{"commenter": "@commenter_0", "text": "Comment 0"}
	)
	assert_dict(safe_post).not_contains_keys(["factuality"])


func test_to_safe_post_includes_id_and_public_fields_without_factuality() -> void:
	var post: PostResource = _create_situation().posts[0]
	post.id = &"post_042"
	post.source = "Lunaria Times"
	post.posted_at = "3 hours ago"
	post.segment = SituationSegmentResource.Segment.WHAT
	post.text = "Clinic visits stayed steady all week."
	post.likes = 412
	post.factuality = PostResource.Factuality.FALSE

	var safe_post: Dictionary = SituationLoader.to_safe_post(post)

	assert_int(safe_post.size()).is_equal(8)
	assert_str(str(safe_post["id"])).is_equal("post_042")
	assert_str(str(safe_post["source"])).is_equal("Lunaria Times")
	assert_str(str(safe_post["posted_at"])).is_equal("3 hours ago")
	assert_int(int(safe_post["segment"])).is_equal(SituationSegmentResource.Segment.WHAT)
	assert_str(str(safe_post["text"])).is_equal("Clinic visits stayed steady all week.")
	assert_int(int(safe_post["likes"])).is_equal(412)
	assert_int(int(safe_post["shares"])).is_equal(post.shares)
	assert_array(safe_post["comments"]).has_size(post.comments.size())
	assert_bool(safe_post.has("factuality")).is_false()


func _find_cached_situation_by_claim(claim: String) -> SituationResource:
	for situation_id: StringName in SituationLoader.list_situation_ids(VIRUS_TOPIC):
		var path: String = (
			SituationLoader.RESOURCE_DIR
			+ String(VIRUS_TOPIC)
			+ "/"
			+ String(situation_id)
			+ ".tres"
		)
		var candidate: SituationResource = load(path)
		if candidate != null and candidate.claim == claim:
			return candidate
	return null


func _create_situation(comment_count: int = SituationLoader.COMMENTS_MIN) -> SituationResource:
	var situation := SituationResource.new()
	situation.claim = "Claim"
	for segment_value: SituationSegmentResource.Segment in (
		SituationSegmentResource.Segment.values()
	):
		var segment := SituationSegmentResource.new()
		segment.segment = segment_value
		segment.text = "Segment"
		situation.segments.append(segment)

	var post := PostResource.new()
	post.source = "Source"
	post.posted_at = "1 hour ago"
	post.text = "Post"
	post.likes = 10
	post.shares = 2
	for i: int in range(comment_count):
		var comment := CommentResource.new()
		comment.commenter = "@commenter_%d" % i
		comment.text = "Comment %d" % i
		post.comments.append(comment)
	situation.posts.append(post)
	return situation
