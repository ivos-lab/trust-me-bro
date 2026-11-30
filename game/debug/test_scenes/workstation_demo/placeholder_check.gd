## Placeholder rule for the workstation demo: checks hold duration, then compares a WHO claim.
extends WorkstationCheck


## Minimum hold duration the host accepts before computing a result.
const HOLD_SECONDS: float = 1.5
## Stands in for a SituationSlot's truth_factor until IV-71 [S-8] Situation data format.
const TRUTH_FACTOR: Array[String] = ["VM Baronda", "Vice Mayor Baronda"]
const SUMMARIES: Dictionary = {
	WorkstationResult.ResultType.GREEN: "The records name the same person.",
	WorkstationResult.ResultType.RED: "The records name someone else.",
	WorkstationResult.ResultType.YELLOW: "The post does not say who.",
}

var _logger: Callable


func set_logger(p_logger: Callable) -> void:
	_logger = p_logger


func _compute_result(p_post: Post, p_activity_output: Dictionary) -> WorkstationResult:
	var held_seconds: float = float(p_activity_output.get("held_seconds", 0.0))
	_log("_compute_result(post=%s, output=%s)" % [p_post.id, p_activity_output])
	if held_seconds < HOLD_SECONDS:
		_log("rejected: held %.2fs < %.2fs -> return null" % [held_seconds, HOLD_SECONDS])
		return null

	var color: WorkstationResult.ResultType = compare_slot(p_post.content, TRUTH_FACTOR)
	var color_name: String = WorkstationResult.ResultType.keys()[color]
	_log('compare_slot("%s", %s) -> %s' % [p_post.content, TRUTH_FACTOR, color_name])
	return WorkstationResult.new(
		p_post.id, workstation_id, "Placeholder records", SUMMARIES[color], color
	)


func _log(p_message: String) -> void:
	if _logger.is_valid():
		_logger.call("WorkstationCheck", p_message)
