class_name CallMeetingRules

## Pure rules for who may call a meeting, and when, with no node, UI, or network dependencies.
## This only answers; the host starts the meeting and pauses the match clock.

# How long nobody can use the megaphone at the start of a match, and after a meeting ends.
const MEGAPHONE_WAIT_SEC := 30.0


## Roles are secret, so this never asks for one: the Peddler uses the megaphone like anyone else.
static func can_call_meeting(
	caller: PlayerInfo, is_meeting_active: bool, is_megaphone_ready: bool
) -> bool:
	if caller == null or caller.connection_state == PlayerInfo.ConnectionState.OUT:
		return false
	if is_meeting_active:
		return false
	if not is_megaphone_ready:
		return false
	return true
