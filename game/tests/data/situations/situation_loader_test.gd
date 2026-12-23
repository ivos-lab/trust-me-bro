extends GdUnitTestSuite

## Tests for SituationLoader validation and safe client post serialization.

const VIRUS_DIR := "res://data/situations/resources/virus/"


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
	var situation_ids: Array[StringName] = SituationLoader.list_situation_ids(&"virus")
	assert_array(situation_ids).is_not_empty()

	for situation_id: StringName in situation_ids:
		var situation: SituationResource = load(VIRUS_DIR + situation_id + ".tres")
		var problem: String = SituationLoader.validate_situation(situation)
		assert_str(problem).append_failure_message(situation_id).is_empty()


func test_to_safe_post_has_shares_and_comments_but_no_host_only_fields() -> void:
	var post: PostResource = _create_situation().posts[0]

	var safe_post: Dictionary = SituationLoader.to_safe_post(post)

	assert_int(safe_post["shares"]).is_equal(post.shares)
	assert_array(safe_post["comments"]).has_size(post.comments.size())
	assert_dict(safe_post["comments"][0]).is_equal(
		{"commenter": "@commenter_0", "text": "Comment 0"}
	)
	assert_dict(safe_post).not_contains_keys(["factuality", "segment"])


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
