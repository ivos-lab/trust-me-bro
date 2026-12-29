# gdlint: disable=max-public-methods
extends GdUnitTestSuite

## Tests for SituationLoader validation and safe client post serialization.
## One behaviour per test means more test methods than gdlint's 20 public method limit.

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


func test_load_situation_file_every_virus_file_loads() -> void:
	var situation_ids: Array[StringName] = SituationLoader.list_situation_ids(VIRUS_TOPIC)
	assert_array(situation_ids).is_not_empty()

	for situation_id: StringName in situation_ids:
		var situation: SituationResource = SituationLoader.load_situation_file(
			VIRUS_DIR + situation_id + ".tres"
		)
		assert_object(situation).append_failure_message(situation_id).is_not_null()


func test_validate_situation_broken_post_id_names_the_field(
	case_name: String,
	id: StringName,
	expected_problem: String,
	_test_parameters := [
		["empty", &"", "posts[0].id is empty"],
		["wrong prefix", &"fake_001", "posts[0].id 'fake_001' is not post_ and 3 digits"],
		["too short", &"post_1", "posts[0].id 'post_1' is not post_ and 3 digits"],
		["not a number", &"post_abc", "posts[0].id 'post_abc' is not post_ and 3 digits"],
	]
) -> void:
	var situation: SituationResource = _create_situation()
	situation.posts[0].id = id

	var problem: String = SituationLoader.validate_situation(situation)

	assert_str(problem).append_failure_message(case_name).is_equal(expected_problem)


func test_validate_situation_post_id_shared_with_peddler_fake_is_rejected() -> void:
	var situation: SituationResource = _create_situation()
	situation.peddler_fakes = [_create_fake_post(&"post_001")]

	var problem: String = SituationLoader.validate_situation(situation)

	assert_str(problem).is_equal("peddler_fakes[0].id 'post_001' is used twice")


func test_validate_situation_peddler_fake_must_be_false(
	case_name: String,
	factuality: PostResource.Factuality,
	expected_problem: String,
	_test_parameters := [
		["false", PostResource.Factuality.FALSE, ""],
		["true", PostResource.Factuality.TRUE, "peddler_fakes[0].factuality is not FALSE"],
		[
			"lacks evidence",
			PostResource.Factuality.LACKS_EVIDENCE,
			"peddler_fakes[0].factuality is not FALSE"
		],
	]
) -> void:
	var situation: SituationResource = _create_situation()
	var fake_post := _create_fake_post(&"post_002")
	fake_post.factuality = factuality
	situation.peddler_fakes = [fake_post]

	var problem: String = SituationLoader.validate_situation(situation)

	assert_str(problem).append_failure_message(case_name).is_equal(expected_problem)


func test_validate_situation_broken_record_names_the_field(
	case_name: String,
	field: StringName,
	value: Variant,
	expected_problem: String,
	_test_parameters := [
		["no id", &"id", &"", "id is empty"],
		[
			"id hints at a fake",
			&"id",
			&"barangay_hall_fake_01",
			"id 'barangay_hall_fake_01' is not barangay_hall_ and 3 digits"
		],
		[
			"id of another workstation",
			&"id",
			&"pisonet_001",
			"id 'pisonet_001' is not barangay_hall_ and 3 digits"
		],
		[
			"unknown workstation",
			&"workstation_id",
			&"library",
			"workstation_id 'library' is not a real workstation"
		],
		["spaces-only body", &"body", "   ", "body is empty"],
		["no posts", &"related_post_ids", [], "related_post_ids is empty"],
		[
			"post outside the situation",
			&"related_post_ids",
			[&"post_001", &"post_999"],
			"related_post_ids[1] 'post_999' is not a post in this situation"
		],
		[
			"same post twice",
			&"related_post_ids",
			[&"post_001", &"post_001"],
			"related_post_ids[1] 'post_001' is listed twice"
		],
		["workstation's own field", &"office_name", "", "office_name is empty"],
	]
) -> void:
	var genuine_situation: SituationResource = _create_situation()
	var fake_situation: SituationResource = _create_situation()
	var record := _create_record()
	if value is Array:
		record.related_post_ids.assign(value)
	else:
		record.set(field, value)
	genuine_situation.records = [record]
	fake_situation.planted_fake_records = [record]

	var genuine_problem: String = SituationLoader.validate_situation(genuine_situation)
	var fake_problem: String = SituationLoader.validate_situation(fake_situation)

	assert_str(genuine_problem).append_failure_message(case_name).is_equal(
		"records[0]: " + expected_problem
	)
	assert_str(fake_problem).append_failure_message(case_name).is_equal(
		"planted_fake_records[0]: " + expected_problem
	)


func test_validate_situation_genuine_and_fake_record_share_id_is_rejected() -> void:
	var situation: SituationResource = _create_situation()
	situation.records = [_create_record()]
	situation.planted_fake_records = [_create_record()]

	var problem: String = SituationLoader.validate_situation(situation)

	assert_str(problem).is_equal("planted_fake_records[0]: id 'barangay_hall_001' is used twice")


func test_validate_situation_record_may_link_to_peddler_fake() -> void:
	var situation: SituationResource = _create_situation()
	situation.peddler_fakes = [_create_fake_post(&"post_002")]
	var record := _create_record()
	record.related_post_ids = [&"post_002"]
	situation.records = [record]

	assert_str(SituationLoader.validate_situation(situation)).is_empty()


func test_load_situation_file_without_record_folders_has_no_records() -> void:
	var path: String = _save_situation("no_records")

	var situation: SituationResource = SituationLoader.load_situation_file(path)

	assert_object(situation).is_not_null()
	assert_array(situation.records).is_empty()
	assert_array(situation.planted_fake_records).is_empty()


func test_load_situation_file_fills_records_from_their_folders() -> void:
	var path: String = _save_situation("both_folders")
	var fake_record := _create_record(&"barangay_hall_002")
	fake_record.related_post_ids = [&"post_002"]
	_save_record(path, SituationLoader.RECORDS_DIR, _create_record(), "a.tres")
	_save_record(path, SituationLoader.PLANTED_FAKE_RECORDS_DIR, fake_record, "b.tres")

	var situation: SituationResource = SituationLoader.load_situation_file(path)

	assert_object(situation).is_not_null()
	var genuine: Array[WorkstationRecordResource] = situation.get_records(
		WorkstationIds.BARANGAY_HALL, situation.posts[0]
	)
	var fakes: Array[WorkstationRecordResource] = situation.get_planted_fake_records(
		WorkstationIds.BARANGAY_HALL, situation.peddler_fakes[0]
	)
	assert_array(genuine).has_size(1)
	assert_dict(genuine[0].to_public_dict()).is_equal(_create_record().to_public_dict())
	assert_array(fakes).has_size(1)
	assert_dict(fakes[0].to_public_dict()).is_equal(fake_record.to_public_dict())


func test_load_situation_file_twice_does_not_share_changes() -> void:
	var path: String = _save_situation("loaded_twice")
	_save_record(path, SituationLoader.RECORDS_DIR, _create_record(), "a.tres")
	var first: SituationResource = SituationLoader.load_situation_file(path)
	first.posts[0].text = "Changed during the first match"

	var second: SituationResource = SituationLoader.load_situation_file(path)

	assert_array(second.records).has_size(1)
	assert_str(second.posts[0].text).is_equal("Post")


func test_load_situation_file_broken_record_reports_file_and_field() -> void:
	var path: String = _save_situation("broken_record")
	var record := _create_record()
	record.body = ""
	var record_path: String = _save_record(path, SituationLoader.RECORDS_DIR, record, "a.tres")

	await (
		assert_error(func() -> void: SituationLoader.load_situation_file(path))
		. is_push_error(path + ": " + record_path + ": body is empty")
	)


func test_load_situation_file_other_resource_in_records_reports_file() -> void:
	var path: String = _save_situation("not_a_record")
	var stray_path: String = _save_record(
		path, SituationLoader.RECORDS_DIR, CommentResource.new(), "a.tres"
	)

	await (
		assert_error(func() -> void: SituationLoader.load_situation_file(path))
		. is_push_error(path + ": " + stray_path + " isn't a workstation record")
	)


func test_load_situation_assigns_deterministic_unique_post_ids() -> void:
	var situation: SituationResource = SituationLoader.load_situation(VIRUS_TOPIC)

	assert_object(situation).is_not_null()
	assert_int(situation.posts.size()).is_equal(EXPECTED_POST_COUNT)
	var saved: SituationResource = _find_cached_situation_by_claim(situation.claim)
	assert_object(saved).is_not_null()

	var seen_ids: Dictionary[StringName, bool] = {}
	for i: int in range(situation.posts.size()):
		var post: PostResource = situation.posts[i]
		assert_str(String(post.id)).is_equal(String(saved.posts[i].id))
		assert_bool(seen_ids.has(post.id)).is_false()
		seen_ids[post.id] = true


func test_load_situation_by_id_loads_exact_situation_with_deterministic_ids() -> void:
	var situation_ids: Array[StringName] = SituationLoader.list_situation_ids(VIRUS_TOPIC)
	assert_array(situation_ids).is_not_empty()
	var target_id: StringName = situation_ids[0]

	var first: SituationResource = SituationLoader.load_situation_by_id(VIRUS_TOPIC, target_id)
	var second: SituationResource = SituationLoader.load_situation_by_id(VIRUS_TOPIC, target_id)

	assert_object(first).is_not_null()
	assert_object(second).is_not_null()
	assert_str(first.claim).is_equal(second.claim)
	assert_int(first.posts.size()).is_equal(EXPECTED_POST_COUNT)
	var saved: SituationResource = load(VIRUS_DIR + target_id + ".tres")
	assert_str(String(first.posts[0].id)).is_equal(String(saved.posts[0].id))
	assert_str(String(first.posts[0].id)).is_equal(String(second.posts[0].id))
	assert_object(SituationLoader.load_situation_by_id(&"", target_id)).is_null()
	assert_object(SituationLoader.load_situation_by_id(VIRUS_TOPIC, &"")).is_null()


func test_load_situation_returns_isolated_duplicates() -> void:
	var first: SituationResource = SituationLoader.load_situation(VIRUS_TOPIC)
	assert_object(first).is_not_null()

	var original_claim: String = first.claim
	var original_first_text: String = first.posts[0].text
	var original_first_id: StringName = first.posts[0].id
	var cached_match: SituationResource = _find_cached_situation_by_claim(original_claim)
	assert_object(cached_match).is_not_null()

	# Mutate the first duplicate's claim, array, and post fields.
	first.claim = "MUTATED_CLAIM"
	first.posts[0].text = "MUTATED_TEXT"
	first.posts[0].id = &"mutated_id"
	first.posts.pop_back()

	# Cached resource must stay untouched (including the post.id saved on disk).
	assert_str(cached_match.claim).is_equal(original_claim)
	assert_int(cached_match.posts.size()).is_equal(EXPECTED_POST_COUNT)
	assert_str(cached_match.posts[0].text).is_equal(original_first_text)
	assert_str(String(cached_match.posts[0].id)).is_equal(String(original_first_id))

	# A fresh load must not see any mutation from the first duplicate.
	var second: SituationResource = SituationLoader.load_situation(VIRUS_TOPIC)
	assert_object(second).is_not_null()
	assert_int(second.posts.size()).is_equal(EXPECTED_POST_COUNT)
	assert_str(second.claim).is_not_equal("MUTATED_CLAIM")
	assert_str(second.posts[0].text).is_not_equal("MUTATED_TEXT")
	assert_str(String(second.posts[0].id)).is_not_equal("mutated_id")


func test_to_safe_post_has_shares_and_comments_but_no_host_only_fields() -> void:
	var post: PostResource = _create_situation().posts[0]
	post.id = &"post_042"
	post.factuality = PostResource.Factuality.FALSE

	var safe_post: Dictionary = SituationLoader.to_safe_post(post)

	assert_str(str(safe_post["id"])).is_equal("post_042")
	assert_int(safe_post["shares"]).is_equal(post.shares)
	assert_array(safe_post["comments"]).has_size(post.comments.size())
	assert_dict(safe_post["comments"][0]).is_equal(
		{"commenter": "@commenter_0", "text": "Comment 0"}
	)
	assert_dict(safe_post).not_contains_keys(["factuality", "segment"])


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

	situation.posts.append(_create_post(&"post_001", comment_count))
	return situation


func _create_post(
	id: StringName, comment_count: int = SituationLoader.COMMENTS_MIN
) -> PostResource:
	var post := PostResource.new()
	post.id = id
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
	return post


func _create_fake_post(id: StringName) -> PostResource:
	var post := _create_post(id)
	post.factuality = PostResource.Factuality.FALSE
	return post


func _create_record(id: StringName = &"barangay_hall_001") -> MockRecordResource:
	var record := MockRecordResource.new()
	record.id = id
	record.workstation_id = WorkstationIds.BARANGAY_HALL
	record.body = "The hall is open."
	record.office_name = "Health Office"
	record.related_post_ids = [&"post_001"]
	return record


# Saves a situation the way the editor would and returns its path.
func _save_situation(dir_name: String) -> String:
	var path: String = create_temp_dir(dir_name) + "/town.tres"
	var situation: SituationResource = _create_situation()
	situation.peddler_fakes = [_create_fake_post(&"post_002")]
	assert_int(ResourceSaver.save(situation, path)).is_equal(OK)
	return path


func _save_record(situation_path: String, folder: String, record: Resource, file: String) -> String:
	var dir_path: String = situation_path.get_basename() + "/" + folder + "barangay_hall/"
	DirAccess.make_dir_recursive_absolute(dir_path)
	assert_int(ResourceSaver.save(record, dir_path + file)).is_equal(OK)
	return dir_path + file
