## DRAFT: which workstations the Peddler has interfered with, and what that does to a result.
##
## One per match, owned by the host, and never sent to a phone. Interfering sets a trap on a
## workstation for DURATION_SECONDS. Any result made there while the trap is active has green
## and red swapped. Yellow stays yellow. Who may interfere, how often and from where belongs to
## IV-100 [S-37] Interfere at a workstation, which replaces this draft.
class_name InterferenceState
extends RefCounted


## Prototype value.
const DURATION_SECONDS: float = 30.0

## Placeholder wording. IV-100 may build it from the post instead.
const REPLACEMENT_PREFIX: String = "Unfiled note claims: "
const REPLACEMENT_SUFFIX: String = " Publisher and date are missing. Original record: "

var _until_by_workstation_id: Dictionary[StringName, float] = {}


func interfere(p_workstation_id: StringName, p_now: float) -> void:
	_until_by_workstation_id[p_workstation_id] = p_now + DURATION_SECONDS


func is_interfered(p_workstation_id: StringName, p_now: float) -> bool:
	if not _until_by_workstation_id.has(p_workstation_id):
		return false
	return p_now < _until_by_workstation_id[p_workstation_id]


## Changes p_result in place when its workstation is interfered with at p_now.
## The honest color and summary are kept in details, which stays on the host.
func apply_to(p_result: WorkstationResult, p_now: float) -> void:
	if not is_interfered(p_result.workstation_id, p_now):
		return
	if p_result.color == WorkstationResult.ResultType.YELLOW:
		return

	p_result.details["original_color"] = p_result.color
	p_result.details["original_summary"] = p_result.summary

	var is_green: bool = p_result.color == WorkstationResult.ResultType.GREEN
	p_result.color = WorkstationResult.ResultType.RED if is_green else WorkstationResult.ResultType.GREEN

	var claim: String = "This claim is wrong." if is_green else "This claim is confirmed."
	p_result.summary = REPLACEMENT_PREFIX + claim + REPLACEMENT_SUFFIX + p_result.summary
	p_result.interfered = true
