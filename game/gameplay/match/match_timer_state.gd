class_name MatchTimerState
extends RefCounted

# Public match clock data. Only MatchTimerRules changes it.
# Invariant: to_dict() holds exactly these four fields, so nothing private can ride along.

var duration_sec: float = 0.0
var time_left_sec: float = 0.0
var pause_reasons: Array[StringName] = []
var revision: int = 0


func to_dict() -> Dictionary:
	var serialized_reasons: Array[String] = []
	for reason: StringName in pause_reasons:
		serialized_reasons.append(String(reason))

	return {
		"duration_sec": duration_sec,
		"time_left_sec": time_left_sec,
		"pause_reasons": serialized_reasons,
		"revision": revision,
	}


func duplicate_state() -> MatchTimerState:
	return MatchTimerState.from_dict(to_dict())


## Trusted input only (a local copy). Network input goes through MatchTimerRules.apply_snapshot().
static func from_dict(data: Dictionary) -> MatchTimerState:
	var state: MatchTimerState = MatchTimerState.new()
	state.duration_sec = float(data.get("duration_sec", 0.0))
	state.time_left_sec = float(data.get("time_left_sec", 0.0))
	state.revision = int(data.get("revision", 0))

	var raw_reasons: Variant = data.get("pause_reasons", [])
	if raw_reasons is Array:
		for item: Variant in raw_reasons:
			if item is String or item is StringName:
				state.pause_reasons.append(StringName(item))

	return state
