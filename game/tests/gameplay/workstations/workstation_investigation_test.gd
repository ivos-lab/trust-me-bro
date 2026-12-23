extends GdUnitTestSuite

## Tests for how one investigation moves between phases.


func test_complete_minigame_record_found_reveals_it() -> void:
	var investigation := _create_investigation()
	var record := TestRecord.new()

	var changed: bool = investigation.complete_minigame(record)

	assert_bool(changed).is_true()
	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)
	assert_object(investigation.record).is_same(record)


func test_complete_minigame_no_record_shows_nothing() -> void:
	var investigation := _create_investigation()

	var changed: bool = investigation.complete_minigame(null)

	assert_bool(changed).is_true()
	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.NOTHING)
	assert_object(investigation.record).is_null()


func test_complete_minigame_twice_keeps_first_record() -> void:
	var investigation := _create_investigation()
	var first_record := TestRecord.new()
	investigation.complete_minigame(first_record)

	var changed: bool = investigation.complete_minigame(TestRecord.new())

	assert_bool(changed).is_false()
	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.RECORD_REVEALED)
	assert_object(investigation.record).is_same(first_record)


func test_complete_minigame_after_nothing_changes_nothing() -> void:
	var investigation := _create_investigation()
	investigation.complete_minigame(null)

	var changed: bool = investigation.complete_minigame(TestRecord.new())

	assert_bool(changed).is_false()
	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.NOTHING)
	assert_object(investigation.record).is_null()


func test_tear_record_revealed_record_clears_it() -> void:
	var investigation := _create_investigation()
	investigation.complete_minigame(TestRecord.new())

	var changed: bool = investigation.tear_record()

	assert_bool(changed).is_true()
	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.RECORD_TORN)
	assert_object(investigation.record).is_null()


func test_tear_record_during_minigame_changes_nothing() -> void:
	var investigation := _create_investigation()

	var changed: bool = investigation.tear_record()

	assert_bool(changed).is_false()
	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.MINIGAME)


func test_tear_record_twice_returns_false() -> void:
	var investigation := _create_investigation()
	investigation.complete_minigame(TestRecord.new())
	investigation.tear_record()

	var changed: bool = investigation.tear_record()

	assert_bool(changed).is_false()
	assert_int(investigation.current_phase).is_equal(WorkstationInvestigation.Phase.RECORD_TORN)


func test_can_give_verdict_record_revealed_returns_true() -> void:
	var investigation := _create_investigation()
	investigation.complete_minigame(TestRecord.new())

	var can_give: bool = investigation.can_give_verdict()

	assert_bool(can_give).is_true()


func test_can_give_verdict_during_minigame_returns_false() -> void:
	var investigation := _create_investigation()

	var can_give: bool = investigation.can_give_verdict()

	assert_bool(can_give).is_false()


func test_can_give_verdict_after_nothing_returns_false() -> void:
	var investigation := _create_investigation()
	investigation.complete_minigame(null)

	var can_give: bool = investigation.can_give_verdict()

	assert_bool(can_give).is_false()


func test_can_give_verdict_after_tear_returns_false() -> void:
	var investigation := _create_investigation()
	investigation.complete_minigame(TestRecord.new())
	investigation.tear_record()

	var can_give: bool = investigation.can_give_verdict()

	assert_bool(can_give).is_false()


func _create_investigation() -> WorkstationInvestigation:
	return WorkstationInvestigation.new(&"print_shop", PostResource.new())


class TestRecord:
	extends WorkstationRecordResource
