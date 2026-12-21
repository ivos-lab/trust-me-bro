class_name CallMeetingRules

## Pure rules for who may call a meeting, and when, with no node, UI, or network dependencies.
## This only answers; the host starts the meeting and pauses the match clock.

# How long nobody can ring the bell after a meeting ends.
const BELL_WAIT_SEC := 30.0


## Pass INF for seconds_since_last_meeting when the match has had no meeting yet.
## Roles are secret, so this never asks for one: the Peddler rings the bell like anyone else.
static func can_call_meeting(
	caller: PlayerInfo,
	is_meeting_active: bool,
	seconds_since_last_meeting: float
) -> bool:
	if caller == null or caller.connection_state == PlayerInfo.ConnectionState.OUT:
		return false
	if is_meeting_active:
		return false
	if seconds_since_last_meeting < BELL_WAIT_SEC:
		return false
	return true
