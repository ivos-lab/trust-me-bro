class_name MatchTimerState

## Public match clock data. Only MatchTimerRules changes it.
## Invariant: to_dict() holds exactly these four fields, so nothing private can ride along.

var duration_sec := 0.0
var time_left_sec := 0.0
var pause_reasons: Array[MatchTimerRules.PauseReason] = []
var revision := 0


func to_dict() -> Dictionary:
	var serialized_reasons: Array[int] = []
	for reason: MatchTimerRules.PauseReason in pause_reasons:
		serialized_reasons.append(reason)

	return {
		"duration_sec": duration_sec,
		"time_left_sec": time_left_sec,
		"pause_reasons": serialized_reasons,
		"revision": revision,
	}
