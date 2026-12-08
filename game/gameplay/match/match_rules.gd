class_name MatchRules
extends RefCounted

# Pure match lifecycle rules with no node, UI, or network dependencies.
# A match ends at most once; each end carries one of these reasons.

const END_REASON_TIME_UP: StringName = &"TIME_UP"

# The clock starts when every connected player is done with the role reveal, or after this long.
const REVEAL_TIMEOUT_SEC: float = 20.0


# Done ids that are not connected (dropped players, unknown ids) are ignored.
static func is_reveal_done(connected_ids: Array[StringName], done_ids: Array[StringName]) -> bool:
	for player_id: StringName in connected_ids:
		if not done_ids.has(player_id):
			return false
	return true
