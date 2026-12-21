class_name WorkstationResult

## What one check at a workstation shows about one post.
##
## GREEN backs the post, RED shows it is wrong, and YELLOW does not settle it.
## Built on the host and sent to the checking player's phone.

enum ResultType {
	GREEN,
	YELLOW,
	RED,
}

var color: ResultType
var post_id: StringName
var workstation_id: StringName
var source_label: String
var summary: String
## Which part of the situation the post is about (WHO, WHAT, ...). WorkstationState copies it
## from the checked post, so a workstation's check never sets it.
var segment: SituationSegmentResource.Segment


func _init(
	p_post_id: StringName,
	p_workstation_id: StringName,
	p_source_label: String,
	p_summary: String,
	p_color: ResultType
) -> void:
	post_id = p_post_id
	workstation_id = p_workstation_id
	source_label = p_source_label
	summary = p_summary
	color = p_color


func to_dict() -> Dictionary:
	return {
		"post_id": post_id,
		"workstation_id": workstation_id,
		"source_label": source_label,
		"summary": summary,
		"color": color,
		"segment": segment,
	}


static func from_dict(p_dict: Dictionary) -> WorkstationResult:
	var result := (
		WorkstationResult
		. new(
			p_dict["post_id"],
			p_dict["workstation_id"],
			p_dict["source_label"],
			p_dict["summary"],
			p_dict["color"],
		)
	)
	result.segment = p_dict["segment"]
	return result
