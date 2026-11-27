extends Resource
class_name SituationSegmentResource

enum Segment {
	WHO,
	WHAT,
	WHEN,
	WHERE,
	WHY,
	HOW
}

@export var segment: Segment
@export var detail: String
