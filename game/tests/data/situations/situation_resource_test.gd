extends GdUnitTestSuite

## Tests for looking up a post's records at a workstation.


func test_get_records_returns_every_match_for_workstation_and_post() -> void:
	var situation := SituationResource.new()
	var first := _create_record(WorkstationIds.PRINT_SHOP, [&"post_001"])
	var second := _create_record(WorkstationIds.PRINT_SHOP, [&"post_002", &"post_001"])
	var other_post := _create_record(WorkstationIds.PRINT_SHOP, [&"post_002"])
	var other_workstation := _create_record(WorkstationIds.PISONET, [&"post_001"])
	situation.records = [first, other_post, second, other_workstation]

	var matches: Array[WorkstationRecordResource] = situation.get_records(
		WorkstationIds.PRINT_SHOP, _create_post(&"post_001")
	)

	assert_array(matches).contains_exactly([first, second])


func test_get_records_no_match_returns_empty() -> void:
	var situation := SituationResource.new()
	situation.records = [_create_record(WorkstationIds.PRINT_SHOP, [&"post_001"])]

	var matches: Array[WorkstationRecordResource] = situation.get_records(
		WorkstationIds.SUPERMARKET, _create_post(&"post_001")
	)

	assert_array(matches).is_empty()


func test_lookups_keep_genuine_and_fake_records_apart() -> void:
	var situation := SituationResource.new()
	var genuine := _create_record(WorkstationIds.PRINT_SHOP, [&"post_001"])
	var fake := _create_record(WorkstationIds.PRINT_SHOP, [&"post_001"])
	situation.records = [genuine]
	situation.planted_fake_records = [fake]
	var post := _create_post(&"post_001")

	var genuine_matches := situation.get_records(WorkstationIds.PRINT_SHOP, post)
	var fake_matches := situation.get_planted_fake_records(WorkstationIds.PRINT_SHOP, post)

	assert_array(genuine_matches).contains_exactly([genuine])
	assert_array(fake_matches).contains_exactly([fake])


func _create_post(id: StringName) -> PostResource:
	var post := PostResource.new()
	post.id = id
	return post


func _create_record(
	workstation_id: StringName, related_post_ids: Array[StringName]
) -> MockRecordResource:
	var record := MockRecordResource.new()
	record.workstation_id = workstation_id
	record.related_post_ids = related_post_ids
	return record
