extends GdUnitTestSuite

## Tests for MatchTimerRules duration and time formatting.

# AC 3: a match lasts 4 minutes. A literal, so changing MATCH_DURATION_SEC fails this suite.
const FOUR_MINUTES_SEC := 240.0


func test_match_duration_is_four_minutes() -> void:
	assert_float(MatchTimerRules.MATCH_DURATION_SEC).is_equal(FOUR_MINUTES_SEC)


func test_format_time_zero_shows_zero() -> void:
	assert_str(MatchTimerRules.format_time(0)).is_equal("0:00")


func test_format_time_negative_shows_zero() -> void:
	assert_str(MatchTimerRules.format_time(-1)).is_equal("0:00")


func test_format_time_whole_match_shows_four_minutes() -> void:
	assert_str(MatchTimerRules.format_time(int(FOUR_MINUTES_SEC))).is_equal("4:00")


func test_format_time_under_a_minute_pads_the_seconds() -> void:
	assert_str(MatchTimerRules.format_time(9)).is_equal("0:09")


func test_format_time_past_a_minute_splits_minutes_and_seconds() -> void:
	assert_str(MatchTimerRules.format_time(61)).is_equal("1:01")
