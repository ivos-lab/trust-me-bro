class_name SampleCheck
extends WorkstationCheck

## Sample host-side check rule for the debug demo.
##
## Maps a post's factuality directly to GREEN, RED, or YELLOW with placeholder summaries.

const SOURCE_LABEL := "Sample records"
const SUMMARIES := {
	WorkstationResult.ResultType.GREEN: "The records back this post.",
	WorkstationResult.ResultType.RED: "The records contradict this post.",
	WorkstationResult.ResultType.YELLOW: "The records do not settle this post yet.",
}


func _compute_result(p_post: PostResource, _p_now: float) -> WorkstationResult:
	var color := result_type_from_factuality(p_post.factuality)
	return WorkstationResult.new(
		p_post.id, workstation_id, SOURCE_LABEL, SUMMARIES[color], color
	)
