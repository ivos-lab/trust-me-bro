class_name SituationSegmentResource
extends Resource

enum Segment {
	WHO,
	WHAT,
	WHEN,
	WHERE,
	WHY,
	HOW,
}

@export var segment: Segment  #who what etch of situation
@export var text: String  #text about the segment of situation
