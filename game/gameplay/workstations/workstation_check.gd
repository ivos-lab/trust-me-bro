## Rules for one kind of workstation check. Host only.
##
## Each workstation extends this and fills in _compute_result. finish() is the shared recipe:
## it refuses stale checks, applies interference and marks results for closed posts.
@abstract
class_name WorkstationCheck
extends RefCounted


var workstation_id: StringName
## Off by default: a workstation opts in to Peddler interference.
var can_be_interfered: bool = false


func _init(p_workstation_id: StringName, p_can_be_interfered: bool = false) -> void:
	workstation_id = p_workstation_id
	can_be_interfered = p_can_be_interfered


## Compares what a post claims for its slot with that slot's accepted answers.
## An empty claim does not settle the slot, so it gives YELLOW.
static func compare_slot(
	p_claimed: String, p_truth_factor: Array[String]
) -> WorkstationResult.ResultType:
	if p_claimed.is_empty():
		return WorkstationResult.ResultType.YELLOW
	if p_claimed not in p_truth_factor:
		return WorkstationResult.ResultType.RED
	return WorkstationResult.ResultType.GREEN


## Makes the result of p_player_id's check on p_post. Returns null when that player is no
## longer checking that post, so a replaced or cancelled check never produces a result.
func finish(
	p_player_id: StringName,
	p_post: Post,
	p_activity_output: Dictionary,
	p_registry: CheckRegistry,
	p_interference: InterferenceState,
	p_now: float
) -> WorkstationResult:
	if p_registry.get_post_id_checked_by(p_player_id) != p_post.id:
		return null

	var result: WorkstationResult = _compute_result(p_post, p_activity_output)
	if result == null:
		return null
	if can_be_interfered:
		p_interference.apply_to(result, p_now)
	result.post_closed = p_registry.is_post_closed(p_post.id)
	return result


## Each workstation's own rule: one post in, its honest result out.
@abstract func _compute_result(p_post: Post, p_activity_output: Dictionary) -> WorkstationResult
