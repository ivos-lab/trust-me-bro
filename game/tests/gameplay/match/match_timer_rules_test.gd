# gdlint: disable=max-public-methods
extends GdUnitTestSuite

# One behaviour per test means more test methods than gdlint's 20 public method limit.

# AC 3: a match lasts 4 minutes. A literal, so changing MATCH_DURATION_SEC fails this suite.
const FOUR_MINUTES_SEC := 240.0
const ONE_SECOND := 1.0
const HALF_SECOND := 0.5
const SECONDS_BEFORE_MEETING := 30.0
const MIDDLE_OF_MATCH_SEC := 100.0
const OVER_LONG_SEC := 1000.0
const ALMOST_DONE_SEC := 0.1


## AC 1: the timer counts down the whole match, not each investigation.
func test_resume_after_meeting_keeps_time_left_from_before() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	MatchTimerRules.tick(timer, SECONDS_BEFORE_MEETING)
	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)
	MatchTimerRules.tick(timer, ONE_SECOND)

	MatchTimerRules.resume(timer, MatchTimerRules.PauseReason.MEETING)

	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC - SECONDS_BEFORE_MEETING)


## AC 2: the timer pauses during meetings.
func test_pause_running_timer_for_meeting_stops_the_clock() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()

	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)

	assert_bool(MatchTimerRules.is_paused(timer)).is_true()
	assert_float(MatchTimerRules.tick(timer, ONE_SECOND)).is_equal(0.0)


## AC 2: the timer resumes after meetings.
func test_resume_after_meeting_restarts_the_clock() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)

	MatchTimerRules.resume(timer, MatchTimerRules.PauseReason.MEETING)

	assert_bool(MatchTimerRules.is_running(timer)).is_true()
	assert_float(MatchTimerRules.tick(timer, ONE_SECOND)).is_equal(ONE_SECOND)


## AC 3: the time is 4 minutes.
func test_create_timer_new_match_has_four_minutes() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()

	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)
	assert_float(timer.duration_sec).is_equal(FOUR_MINUTES_SEC)


## The clock starts with the match: nobody waits for the role reveal.
func test_create_timer_new_match_is_running() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()

	assert_bool(MatchTimerRules.is_running(timer)).is_true()
	assert_array(timer.pause_reasons).is_empty()
	assert_float(MatchTimerRules.tick(timer, ONE_SECOND)).is_equal(ONE_SECOND)


## A reason is held at most once, so one resume always restarts the clock.
func test_pause_same_reason_twice_is_ignored() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)

	var changed: bool = MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)

	assert_bool(changed).is_false()
	assert_array(timer.pause_reasons).contains_exactly([MatchTimerRules.PauseReason.MEETING])
	assert_int(timer.revision).is_equal(1)


func test_resume_after_duplicate_pause_restarts_the_clock() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)
	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)

	MatchTimerRules.resume(timer, MatchTimerRules.PauseReason.MEETING)

	assert_bool(MatchTimerRules.is_running(timer)).is_true()


func test_resume_reason_that_is_not_paused_is_ignored() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()

	var changed: bool = MatchTimerRules.resume(timer, MatchTimerRules.PauseReason.MEETING)

	assert_bool(changed).is_false()
	assert_int(timer.revision).is_equal(0)


func test_tick_less_time_left_than_delta_stops_at_zero() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	timer.time_left_sec = HALF_SECOND

	MatchTimerRules.tick(timer, ONE_SECOND)

	assert_float(timer.time_left_sec).is_equal(0.0)
	assert_bool(MatchTimerRules.is_expired(timer)).is_true()


func test_tick_less_time_left_than_delta_returns_only_the_remaining_seconds() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	timer.time_left_sec = HALF_SECOND

	var elapsed: float = MatchTimerRules.tick(timer, ONE_SECOND)

	assert_float(elapsed).is_equal(HALF_SECOND)


func test_tick_zero_delta_changes_nothing() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()

	var elapsed: float = MatchTimerRules.tick(timer, 0.0)

	assert_float(elapsed).is_equal(0.0)
	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)


func test_tick_negative_delta_changes_nothing() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()

	var elapsed: float = MatchTimerRules.tick(timer, -ONE_SECOND)

	assert_float(elapsed).is_equal(0.0)
	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)


func test_expire_running_timer_sets_time_left_to_zero() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()

	MatchTimerRules.expire(timer)

	assert_float(timer.time_left_sec).is_equal(0.0)
	assert_bool(MatchTimerRules.is_expired(timer)).is_true()


func test_expire_running_timer_keeps_revision() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var revision_before: int = timer.revision

	MatchTimerRules.expire(timer)

	assert_int(timer.revision).is_equal(revision_before)


## Network input: apply_snapshot() decides by revision what a snapshot may change.
func test_apply_snapshot_lower_revision_is_ignored() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	MatchTimerRules.pause(timer, MatchTimerRules.PauseReason.MEETING)
	var late_snapshot: Dictionary = _create_snapshot(MIDDLE_OF_MATCH_SEC, timer.revision - 1, [])

	var changed: bool = MatchTimerRules.apply_snapshot(timer, late_snapshot)

	assert_bool(changed).is_false()
	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)
	assert_array(timer.pause_reasons).contains_exactly([MatchTimerRules.PauseReason.MEETING])


func test_apply_snapshot_equal_revision_updates_time_only() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var revision_before: int = timer.revision
	var snapshot: Dictionary = _create_snapshot(
		MIDDLE_OF_MATCH_SEC, timer.revision, [MatchTimerRules.PauseReason.MEETING]
	)

	var changed: bool = MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_bool(changed).is_true()
	assert_float(timer.time_left_sec).is_equal(MIDDLE_OF_MATCH_SEC)
	assert_array(timer.pause_reasons).is_empty()
	assert_int(timer.revision).is_equal(revision_before)


func test_apply_snapshot_equal_revision_same_time_reports_no_change() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = timer.to_dict()

	var changed: bool = MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_bool(changed).is_false()


func test_apply_snapshot_higher_revision_adopts_pause_reasons_and_revision() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var newer_revision: int = timer.revision + 1
	var snapshot: Dictionary = _create_snapshot(
		MIDDLE_OF_MATCH_SEC, newer_revision, [MatchTimerRules.PauseReason.MEETING]
	)

	var changed: bool = MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_bool(changed).is_true()
	assert_float(timer.time_left_sec).is_equal(MIDDLE_OF_MATCH_SEC)
	assert_array(timer.pause_reasons).contains_exactly([MatchTimerRules.PauseReason.MEETING])
	assert_int(timer.revision).is_equal(newer_revision)


func test_apply_snapshot_nan_time_is_ignored() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = _create_snapshot(NAN, timer.revision + 1, [])

	var changed: bool = MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_bool(changed).is_false()
	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)


func test_apply_snapshot_infinite_time_is_ignored() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = _create_snapshot(INF, timer.revision + 1, [])

	var changed: bool = MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_bool(changed).is_false()
	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)


func test_apply_snapshot_time_above_duration_is_clamped_to_duration() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	timer.time_left_sec = MIDDLE_OF_MATCH_SEC
	var snapshot: Dictionary = _create_snapshot(OVER_LONG_SEC, timer.revision, [])

	MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)


func test_apply_snapshot_negative_time_is_clamped_to_zero() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = _create_snapshot(-OVER_LONG_SEC, timer.revision, [])

	MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_float(timer.time_left_sec).is_equal(0.0)


func test_apply_snapshot_missing_field_is_ignored() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = _create_snapshot(MIDDLE_OF_MATCH_SEC, timer.revision + 1, [])
	snapshot.erase("pause_reasons")

	var changed: bool = MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_bool(changed).is_false()
	assert_float(timer.time_left_sec).is_equal(FOUR_MINUTES_SEC)


func test_apply_snapshot_unknown_pause_reason_is_ignored() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = timer.to_dict()
	snapshot["revision"] = timer.revision + 1
	snapshot["pause_reasons"] = [MatchTimerRules.PauseReason.size()]

	var changed: bool = MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_bool(changed).is_false()
	assert_array(timer.pause_reasons).is_empty()


func test_apply_snapshot_duplicate_pause_reasons_keeps_one() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = _create_snapshot(
		MIDDLE_OF_MATCH_SEC,
		timer.revision + 1,
		[MatchTimerRules.PauseReason.MEETING, MatchTimerRules.PauseReason.MEETING]
	)

	MatchTimerRules.apply_snapshot(timer, snapshot)

	assert_array(timer.pause_reasons).contains_exactly([MatchTimerRules.PauseReason.MEETING])


func test_resume_after_duplicate_snapshot_reasons_restarts_the_clock() -> void:
	var timer: MatchTimerState = MatchTimerRules.create_timer()
	var snapshot: Dictionary = _create_snapshot(
		MIDDLE_OF_MATCH_SEC,
		timer.revision + 1,
		[MatchTimerRules.PauseReason.MEETING, MatchTimerRules.PauseReason.MEETING]
	)
	MatchTimerRules.apply_snapshot(timer, snapshot)

	MatchTimerRules.resume(timer, MatchTimerRules.PauseReason.MEETING)

	assert_bool(MatchTimerRules.is_running(timer)).is_true()


## The label shows time rounded up, so 0:00 appears only when time is really out.
func test_format_time_fraction_of_a_second_rounds_up() -> void:
	assert_str(MatchTimerRules.format_time(ALMOST_DONE_SEC)).is_equal("0:01")


func test_format_time_zero_shows_zero() -> void:
	assert_str(MatchTimerRules.format_time(0.0)).is_equal("0:00")


func test_format_time_negative_shows_zero() -> void:
	assert_str(MatchTimerRules.format_time(-ONE_SECOND)).is_equal("0:00")


func test_format_time_whole_match_shows_four_minutes() -> void:
	assert_str(MatchTimerRules.format_time(FOUR_MINUTES_SEC)).is_equal("4:00")


func test_format_time_rounds_up_into_the_next_minute() -> void:
	assert_str(MatchTimerRules.format_time(59.5)).is_equal("1:00")


# The dictionary the host sends, so a test can break one field at a time.
func _create_snapshot(time_left_sec: float, revision: int, pause_reasons: Array) -> Dictionary:
	return {
		"duration_sec": FOUR_MINUTES_SEC,
		"time_left_sec": time_left_sec,
		"pause_reasons": pause_reasons,
		"revision": revision,
	}
