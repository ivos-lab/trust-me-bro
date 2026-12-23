extends GdUnitTestSuite

## Tests for which verdicts are correct and whose verdicts count.

const TRUE_POST := PostResource.Factuality.TRUE
const FALSE_POST := PostResource.Factuality.FALSE
const LACKS_EVIDENCE := PostResource.Factuality.LACKS_EVIDENCE

const SHARE := VerdictState.Verdict.SHARE
const REPORT := VerdictState.Verdict.REPORT
const UNDECIDED := VerdictState.Verdict.UNDECIDED


func test_is_correct_matches_factuality(
	factuality: PostResource.Factuality,
	verdict: VerdictState.Verdict,
	expected: bool,
	_test_parameters := [
		[TRUE_POST, SHARE, true],
		[TRUE_POST, REPORT, false],
		[TRUE_POST, UNDECIDED, false],
		[FALSE_POST, SHARE, false],
		[FALSE_POST, REPORT, true],
		[FALSE_POST, UNDECIDED, false],
		[LACKS_EVIDENCE, SHARE, false],
		[LACKS_EVIDENCE, REPORT, false],
		[LACKS_EVIDENCE, UNDECIDED, true],
	]
) -> void:
	var is_correct := VerdictRules.is_correct(factuality, verdict)

	assert_bool(is_correct).is_equal(expected)


func test_is_counted_only_for_active_citizen(
	role: RoleRules.Role,
	is_voted_out: bool,
	expected: bool,
	_test_parameters := [
		[RoleRules.Role.CITIZEN, false, true],
		[RoleRules.Role.CITIZEN, true, false],
		[RoleRules.Role.PEDDLER, false, false],
		[RoleRules.Role.PEDDLER, true, false],
		[RoleRules.Role.NONE, false, false],
		[RoleRules.Role.NONE, true, false],
	]
) -> void:
	var is_counted := VerdictRules.is_counted(role, is_voted_out)

	assert_bool(is_counted).is_equal(expected)
