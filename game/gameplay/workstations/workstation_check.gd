@abstract class_name WorkstationCheck

## Host-only rule for one kind of workstation check.
##
## Each workstation extends this and fills in _compute_result(). WorkstationState owns active
## checks and calls _compute_result() when a player finishes a check at this workstation.

var workstation_id: StringName


static func result_type_from_factuality(
	p_factuality: PostResource.Factuality
) -> WorkstationResult.ResultType:
	if p_factuality == PostResource.Factuality.TRUE:
		return WorkstationResult.ResultType.GREEN
	elif p_factuality == PostResource.Factuality.FALSE:
		return WorkstationResult.ResultType.RED
	else:
		return WorkstationResult.ResultType.YELLOW


func _init(p_workstation_id: StringName) -> void:
	workstation_id = p_workstation_id


## Each workstation's own rule: one post in, its honest result out.
## p_now is the match time in seconds. Evidence that has not landed by p_now must not show.
@abstract func _compute_result(p_post: PostResource, p_now: float) -> WorkstationResult
