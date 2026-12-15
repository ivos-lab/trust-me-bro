class_name MatchTimerRules

## Pure match clock rules with no node, UI, or network dependencies.
## There is one MatchTimerState per match; workstations and checks only read match time,
## never own a timer.
## Invariant: only create_timer() and apply_snapshot() can raise time_left_sec.

# Sent to other phones as ints, and every phone runs the same build.
# Add new reasons at the end so the existing values keep their meaning.
enum PauseReason {
	MEETING,
	REVEAL,
}

const MATCH_DURATION_SEC: float = 240.0
const MATCH_TIMER_SYNC_SEC: float = 1.0
# Clients clamp each frame's delta to this, so a phone back from the background cannot jump ahead.
const CLIENT_MAX_TICK_SEC: float = 1.0


static func create_timer() -> MatchTimerState:
	var timer: MatchTimerState = MatchTimerState.new()
	timer.duration_sec = MATCH_DURATION_SEC
	timer.time_left_sec = MATCH_DURATION_SEC
	timer.pause_reasons = [PauseReason.REVEAL]
	return timer


# - Does nothing and returns 0.0 while paused or expired, or when delta is not positive.
# - Removes delta from time_left_sec, never going below 0.0.
# - Returns the running seconds that actually passed (less than delta on the last tick).
# - Does not change revision: ticking is not a state change other phones need to hear about.
static func tick(timer: MatchTimerState, delta: float) -> float:
	if not is_running(timer) or delta <= 0.0:
		return 0.0

	var time_left: float = timer.time_left_sec
	timer.time_left_sec = maxf(0.0, timer.time_left_sec - delta)
	return time_left - timer.time_left_sec


# Runs the clock out. A client calls this when the host says time is up.
# Does not change revision: the host never announced a new state, it only ended the match.
static func expire(timer: MatchTimerState) -> void:
	timer.time_left_sec = 0.0


# Returns true when something changed, so the caller knows to notify the other phones.
static func pause(timer: MatchTimerState, reason: PauseReason) -> bool:
	if timer.pause_reasons.has(reason):
		return false
	timer.pause_reasons.append(reason)
	bump_revision(timer)
	return true


# Returns true when something changed. Other reasons keep the timer paused.
static func resume(timer: MatchTimerState, reason: PauseReason) -> bool:
	if not timer.pause_reasons.has(reason):
		return false
	timer.pause_reasons.erase(reason)
	bump_revision(timer)
	return true


static func is_paused(timer: MatchTimerState) -> bool:
	return not timer.pause_reasons.is_empty()


static func is_expired(timer: MatchTimerState) -> bool:
	return timer.time_left_sec <= 0.0


static func is_running(timer: MatchTimerState) -> bool:
	return not is_paused(timer) and not is_expired(timer)


# Match time for other rules (the workstations' p_now). Frozen while paused.
static func get_elapsed_sec(timer: MatchTimerState) -> float:
	return timer.duration_sec - timer.time_left_sec


static func bump_revision(timer: MatchTimerState) -> void:
	timer.revision += 1


# data is untrusted network input from the host:
# - Ignore it unless it is well-formed: a finite numeric time_left_sec, an int revision,
#   an Array of PauseReason ints.
# - Higher revision than local: adopt time_left_sec, pause_reasons and revision.
# - Equal revision: adopt time_left_sec only (a heartbeat).
# - Lower revision: ignore everything (a late packet).
# - Clamp the adopted time_left_sec into 0.0..timer.duration_sec. Ignore unknown keys.
# Returns true when the local copy changed.
static func apply_snapshot(timer: MatchTimerState, data: Dictionary) -> bool:
	var raw_time: Variant = data.get("time_left_sec")
	var raw_revision: Variant = data.get("revision")
	var raw_reasons: Variant = data.get("pause_reasons")

	# Validate the Variant types first.
	var is_time_number: bool = raw_time is float or raw_time is int
	if not is_time_number or not raw_revision is int or not raw_reasons is Array:
		return false
	var time_left_sec: float = float(raw_time)
	if is_nan(time_left_sec) or is_inf(time_left_sec):
		return false
	var pause_reasons: Array[PauseReason] = []
	for item: Variant in raw_reasons:
		if not item is int or not PauseReason.values().has(item):
			return false
		if not pause_reasons.has(item):
			pause_reasons.append(item)

	var revision: int = raw_revision
	if revision < timer.revision:
		return false

	# Pause reasons only change together with a revision bump, so a heartbeat carries time alone.
	var time_left_before: float = timer.time_left_sec
	timer.time_left_sec = clampf(time_left_sec, 0.0, timer.duration_sec)
	if revision > timer.revision:
		timer.pause_reasons = pause_reasons
		timer.revision = revision
		return true
	return not is_equal_approx(time_left_before, timer.time_left_sec)


# Rounds up, so 0:00 shows only when time is really out.
static func format_time(seconds: float) -> String:
	var whole_seconds: int = maxi(0, ceili(seconds))
	@warning_ignore("integer_division")
	return "%d:%02d" % [whole_seconds / 60, whole_seconds % 60]
