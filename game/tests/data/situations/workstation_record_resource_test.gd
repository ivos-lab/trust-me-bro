extends GdUnitTestSuite

## Tests for what a workstation record matches and what it lets phones see.


func test_is_about_checks_related_post_ids(
	case_name: String,
	post_id: StringName,
	expected: bool,
	_test_parameters := [
		["first linked post", &"post_001", true],
		["second linked post", &"post_002", true],
		["unlinked post", &"post_003", false],
	]
) -> void:
	var record := MockRecordResource.new()
	record.related_post_ids = [&"post_001", &"post_002"]
	var post := PostResource.new()
	post.id = post_id

	var is_about: bool = record.is_about(post)

	assert_bool(is_about).append_failure_message(case_name).is_equal(expected)


func test_to_public_dict_has_only_display_fields() -> void:
	var record := MockRecordResource.new()
	record.id = &"barangay_hall_001"
	record.workstation_id = WorkstationIds.BARANGAY_HALL
	record.title = "Notice"
	record.body = "The hall is open."
	record.office_name = "Health Office"
	record.related_post_ids = [&"post_001"]
	record.segment = SituationSegmentResource.Segment.WHERE

	var public_fields: Dictionary = record.to_public_dict()

	# An exact match, so a new host-only field can't slip through.
	(
		assert_dict(public_fields)
		. is_equal(
			{
				"id": &"barangay_hall_001",
				"workstation_id": WorkstationIds.BARANGAY_HALL,
				"title": "Notice",
				"body": "The hall is open.",
				"office_name": "Health Office",
			}
		)
	)


func test_segment_left_blank_is_not_set() -> void:
	var record := MockRecordResource.new()

	assert_int(record.segment).is_equal(WorkstationRecordResource.SEGMENT_NOT_SET)


func test_segment_inspector_options_match_segment_enum() -> void:
	var record := MockRecordResource.new()
	var expected_options: PackedStringArray = ["Not set:-1"]
	for segment_name: String in SituationSegmentResource.Segment:
		var value: int = SituationSegmentResource.Segment[segment_name]
		expected_options.append("%s:%d" % [segment_name.capitalize(), value])

	var options := ""
	for property: Dictionary in record.get_property_list():
		if property["name"] == "segment":
			options = property["hint_string"]

	assert_str(options).is_equal(",".join(expected_options))
