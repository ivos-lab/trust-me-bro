class_name MatchTimerRules

## Pure match clock numbers with no node, UI, or network dependencies.
## MatchSync owns the clock itself; workstations and checks only read match time, never own a timer.

const MATCH_DURATION_SEC := 240.0


# Shows whole seconds as m:ss.
static func format_time(seconds: int) -> String:
	var whole_seconds: int = maxi(0, seconds)
	@warning_ignore("integer_division")
	return "%d:%02d" % [whole_seconds / 60, whole_seconds % 60]
