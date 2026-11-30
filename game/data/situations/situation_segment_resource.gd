extends Resource
class_name SituationSegmentResource

## The .tres files store these as numbers. Add new values at the end only.
enum Segment {
	WHO,
	WHAT,
	WHEN,
	WHERE,
	WHY,
	HOW,
}

@export var segment: Segment #who what etch of situation
@export var detail: String #detail of situation
