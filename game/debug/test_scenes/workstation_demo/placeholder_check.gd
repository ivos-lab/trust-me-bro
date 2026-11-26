## Placeholder rule for the workstation demo: compares a WHO claim with a fixed answer list.
extends WorkstationCheck


## Stands in for a SituationSlot's truth_factor until IV-71 [S-8] Situation data format.
const TRUTH_FACTOR: Array[String] = ["VM Baronda", "Vice Mayor Baronda"]
const SUMMARIES: Dictionary = {
	WorkstationResult.ResultType.GREEN: "The records name the same person.",
	WorkstationResult.ResultType.RED: "The records name someone else.",
	WorkstationResult.ResultType.YELLOW: "The post does not say who.",
}


func _compute_result(p_post: Post, _p_activity_output: Dictionary) -> WorkstationResult:
	var color: WorkstationResult.ResultType = compare_slot(p_post.content, TRUTH_FACTOR)
	return WorkstationResult.new(
		p_post.id, workstation_id, "Placeholder records", SUMMARIES[color], color
	)
