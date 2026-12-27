extends GdUnitTestSuite

## Tests for how far each verdict moves the blue/red bar.

const SHARE := VerdictState.Verdict.SHARE
const REPORT := VerdictState.Verdict.REPORT
const UNDECIDED := VerdictState.Verdict.UNDECIDED


func test_cross_check_earns_more_than_one_workstation_then_undecided() -> void:
	var undecided := BlueRedBarRules.get_verdict_points(UNDECIDED, true, 2)

	for verdict: VerdictState.Verdict in [SHARE, REPORT]:
		var one_workstation := BlueRedBarRules.get_verdict_points(verdict, true, 1)
		var cross_check := BlueRedBarRules.get_verdict_points(verdict, true, 2)
		assert_int(cross_check).is_greater(one_workstation)
		assert_int(one_workstation).is_greater(undecided)
	assert_int(undecided).is_greater(0)


func test_wrong_verdict_moves_toward_red_after_any_number_of_checks() -> void:
	for verdict: VerdictState.Verdict in [SHARE, REPORT, UNDECIDED]:
		assert_int(BlueRedBarRules.get_verdict_points(verdict, false, 1)).is_less(0)
		assert_int(BlueRedBarRules.get_verdict_points(verdict, false, 2)).is_less(0)


func test_verdict_without_a_checked_workstation_earns_nothing() -> void:
	for verdict: VerdictState.Verdict in [SHARE, REPORT, UNDECIDED]:
		assert_int(BlueRedBarRules.get_verdict_points(verdict, true, 0)).is_equal(0)
		assert_int(BlueRedBarRules.get_verdict_points(verdict, false, 0)).is_equal(0)


func test_add_points_stops_at_both_ends() -> void:
	assert_int(BlueRedBarRules.add_points(50, 3)).is_equal(53)
	assert_int(BlueRedBarRules.add_points(99, 3)).is_equal(100)
	assert_int(BlueRedBarRules.add_points(0, -1)).is_equal(0)
