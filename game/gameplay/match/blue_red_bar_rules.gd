class_name BlueRedBarRules

## Decides how far each verdict moves the blue/red bar, with no node or network dependencies.
##
## The bar is one number from 0 to 100: how much of it is blue. The rest is red.

const START_BLUE_PERCENT := 50
const MAX_BLUE_PERCENT := 100

# TEMP: placeholder points; replace with the values from playtests. Keep this order: a
# cross-check earns the most, then one workstation, then a correct Undecided.
const CROSS_CHECK_POINTS := 3
const ONE_WORKSTATION_POINTS := 2
const CORRECT_UNDECIDED_POINTS := 1
const WRONG_VERDICT_POINTS := -1

# Both Pisonets are one workstation, so using both is not a cross-check.
const CROSS_CHECK_WORKSTATION_COUNT := 2


## Returns points toward blue, or a negative number toward red.
static func get_verdict_points(
	verdict: VerdictState.Verdict, is_correct: bool, workstations_checked: int
) -> int:
	# No check, no points: a guess never moves the bar.
	if workstations_checked <= 0:
		return 0
	if not is_correct:
		return WRONG_VERDICT_POINTS
	if verdict == VerdictState.Verdict.UNDECIDED:
		return CORRECT_UNDECIDED_POINTS
	if workstations_checked >= CROSS_CHECK_WORKSTATION_COUNT:
		return CROSS_CHECK_POINTS
	return ONE_WORKSTATION_POINTS


static func add_points(blue_percent: int, points: int) -> int:
	return clampi(blue_percent + points, 0, MAX_BLUE_PERCENT)
