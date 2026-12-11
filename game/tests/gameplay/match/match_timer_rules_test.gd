extends GdUnitTestSuite

# AC 3: a match lasts 4 minutes. A literal, so changing MATCH_DURATION_SEC fails this suite.
const FOUR_MINUTES_SEC := 240.0
const ONE_SECOND := 1.0
const SECONDS_BEFORE_MEETING := 30.0


## AC 1: the timer counts down the whole match, not each investigation.
func test_resume_after_meeting_keeps_time_left_from_before() -> void:
	var timer: MatchTimerState = _create_running_timer()
	MatchTimerRules.tick(timer, SECONDS_BEFORE_MEETING)
	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)
	MatchTimerRules.tick(timer, ONE_SECOND)

	MatchTimerRules.resume(timer, MatchTimerRules.PauseReason.MEETING)

	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC - SECONDS_BEFORE_MEETING)


## AC 2: the timer pauses during meetings.
func test_pause_running_timer_for_meeting_stops_the_clock() -> void:
	var timer: MatchTimerState = _create_running_timer()

	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)

	assert_bool(MatchTimerRules.is_paused(timer)).is_true()
	assert_float(MatchTimerRules.tick(timer, ONE_SECOND)).is_equal(0.0)


## AC 2: the timer resumes after meetings.
func test_resume_after_meeting_restarts_the_clock() -> void:
	var timer: MatchTimerState = _create_running_timer()
	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)

	MatchTimerRules.resume(timer, MatchTimerRules.PauseReason.MEETING)

	assert_bool(MatchTimerRules.is_running(timer)).is_true()
	assert_float(MatchTimerRules.tick(timer, ONE_SECOND)).is_equal(ONE_SECOND)


## AC 3: the time is 4 minutes.
func test_create_timer_new_match_has_four_minutes() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()

	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)
	assert_float(timer.duration_sec).is_equal(FOUR_MINUTES_SEC)


## Network input: a snapshot with a pause reason this build does not know is dropped.
func test_apply_snapshot_unknown_pause_reason_is_ignored() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = timer.to_dict()
	snapshot["revision"] = timer.revision + 1
	snapshot["pause_reasons"] = [MatchTimerRules.PauseReason.size()]

	var changed: bool = MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_bool(changed).is_false()
	assert_array(timer.pause_reasons).contains_exactly([MatchTimerRules.PauseReason.REVEAL])


# A timer as it is mid-match: the role reveal is over and the clock is counting down.
func _create_running_timer() -> MatchTimerState:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	MatchTimerRules.resume(timer, MatchTimerRules.PauseReason.REVEAL)
	return timer
