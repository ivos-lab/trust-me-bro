extends GdUnitTestSuite

## Tests for remembering seen records, torn records and planted fakes.

const ANA := &"player_ana"
const BEN := &"player_ben"
const POST_1 := &"post_1"
const POST_2 := &"post_2"
const RECORD_A := &"record_a"
const RECORD_B := &"record_b"
const PRINT_SHOP := &"print_shop"
const PISONET := &"pisonet"


func test_has_seen_new_record_returns_false() -> void:
	var record_state := WorkstationRecordState.new()

	assert_bool(record_state.has_seen(ANA, POST_1, RECORD_A)).is_false()


func test_mark_seen_new_record_marks_it_seen() -> void:
	var record_state := WorkstationRecordState.new()

	record_state.mark_seen(ANA, POST_1, RECORD_A)

	assert_bool(record_state.has_seen(ANA, POST_1, RECORD_A)).is_true()


func test_mark_seen_twice_keeps_it_seen() -> void:
	var record_state := WorkstationRecordState.new()

	record_state.mark_seen(ANA, POST_1, RECORD_A)
	record_state.mark_seen(ANA, POST_1, RECORD_A)

	assert_bool(record_state.has_seen(ANA, POST_1, RECORD_A)).is_true()


func test_count_checked_workstations_counts_each_workstation_once_for_that_player_and_post(
) -> void:
	var record_state := WorkstationRecordState.new()

	record_state.mark_workstation_checked(ANA, POST_1, PISONET)
	record_state.mark_workstation_checked(ANA, POST_1, PISONET)
	record_state.mark_workstation_checked(ANA, POST_1, PRINT_SHOP)
	record_state.mark_workstation_checked(ANA, POST_2, PISONET)

	assert_int(record_state.count_checked_workstations(ANA, POST_1)).is_equal(2)
	assert_int(record_state.count_checked_workstations(ANA, POST_2)).is_equal(1)
	assert_int(record_state.count_checked_workstations(BEN, POST_1)).is_equal(0)


func test_mark_seen_leaves_other_players_posts_and_records_unseen() -> void:
	var record_state := WorkstationRecordState.new()

	record_state.mark_seen(ANA, POST_1, RECORD_A)

	assert_bool(record_state.has_seen(BEN, POST_1, RECORD_A)).is_false()
	assert_bool(record_state.has_seen(ANA, POST_2, RECORD_A)).is_false()
	assert_bool(record_state.has_seen(ANA, POST_1, RECORD_B)).is_false()


func test_mark_torn_tears_only_that_record() -> void:
	var record_state := WorkstationRecordState.new()

	record_state.mark_torn(RECORD_A)

	assert_bool(record_state.is_torn(RECORD_A)).is_true()
	assert_bool(record_state.is_torn(RECORD_B)).is_false()


func test_restore_torn_records_restores_every_record() -> void:
	var record_state := WorkstationRecordState.new()
	record_state.mark_torn(RECORD_A)
	record_state.mark_torn(RECORD_B)

	record_state.restore_torn_records()

	assert_bool(record_state.is_torn(RECORD_A)).is_false()
	assert_bool(record_state.is_torn(RECORD_B)).is_false()


func test_restore_torn_records_keeps_seen_records() -> void:
	var record_state := WorkstationRecordState.new()
	record_state.mark_seen(ANA, POST_1, RECORD_A)
	record_state.mark_torn(RECORD_A)

	record_state.restore_torn_records()

	assert_bool(record_state.has_seen(ANA, POST_1, RECORD_A)).is_true()


func test_plant_fake_saves_it_for_that_workstation_and_post_only() -> void:
	var record_state := WorkstationRecordState.new()
	var fake := TestRecord.new()

	var changed: bool = record_state.plant_fake(PRINT_SHOP, POST_1, fake)

	assert_bool(changed).is_true()
	assert_object(record_state.get_active_fake(PRINT_SHOP, POST_1)).is_same(fake)
	assert_object(record_state.get_active_fake(PRINT_SHOP, POST_2)).is_null()
	assert_object(record_state.get_active_fake(PISONET, POST_1)).is_null()


func test_plant_fake_already_planted_keeps_first_fake() -> void:
	var record_state := WorkstationRecordState.new()
	var first_fake := TestRecord.new()
	record_state.plant_fake(PRINT_SHOP, POST_1, first_fake)

	var changed: bool = record_state.plant_fake(PRINT_SHOP, POST_1, TestRecord.new())

	assert_bool(changed).is_false()
	assert_object(record_state.get_active_fake(PRINT_SHOP, POST_1)).is_same(first_fake)


func test_remove_fake_allows_planting_there_again() -> void:
	var record_state := WorkstationRecordState.new()
	record_state.plant_fake(PRINT_SHOP, POST_1, TestRecord.new())

	record_state.remove_fake(PRINT_SHOP, POST_1)

	assert_object(record_state.get_active_fake(PRINT_SHOP, POST_1)).is_null()
	assert_bool(record_state.plant_fake(PRINT_SHOP, POST_1, TestRecord.new())).is_true()


func test_block_planting_refuses_that_post_at_every_workstation() -> void:
	var record_state := WorkstationRecordState.new()

	record_state.block_planting(POST_1)

	assert_bool(record_state.plant_fake(PRINT_SHOP, POST_1, TestRecord.new())).is_false()
	assert_bool(record_state.plant_fake(PISONET, POST_1, TestRecord.new())).is_false()
	assert_bool(record_state.plant_fake(PRINT_SHOP, POST_2, TestRecord.new())).is_true()


func test_block_planting_keeps_fakes_already_planted() -> void:
	var record_state := WorkstationRecordState.new()
	var fake := TestRecord.new()
	record_state.plant_fake(PISONET, POST_1, fake)

	record_state.block_planting(POST_1)

	assert_object(record_state.get_active_fake(PISONET, POST_1)).is_same(fake)


class TestRecord:
	extends WorkstationRecordResource
