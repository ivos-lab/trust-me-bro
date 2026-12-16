extends GdUnitTestSuite

const VIRUS_TOPIC := &"virus"
const EXPECTED_POST_COUNT := 150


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


func test_to_safe_post_includes_id_and_public_fields_without_factuality() -> void:
	var post := PostResource.new()
	post.id = &"post_042"
	post.source = "Lunaria Times"
	post.posted_at = "3 hours ago"
	post.segment = SituationSegmentResource.Segment.WHAT
	post.text = "Clinic visits stayed steady all week."
	post.likes = 412
	post.factuality = PostResource.Factuality.FALSE

	var safe_post: Dictionary = SituationLoader.to_safe_post(post)

	assert_int(safe_post.size()).is_equal(6)
	assert_str(str(safe_post["id"])).is_equal("post_042")
	assert_str(str(safe_post["source"])).is_equal("Lunaria Times")
	assert_str(str(safe_post["posted_at"])).is_equal("3 hours ago")
	assert_int(int(safe_post["segment"])).is_equal(SituationSegmentResource.Segment.WHAT)
	assert_str(str(safe_post["text"])).is_equal("Clinic visits stayed steady all week.")
	assert_int(int(safe_post["likes"])).is_equal(412)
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
		var candidate: SituationResource = load(path) as SituationResource
		if candidate != null and candidate.claim == claim:
			return candidate
	return null
