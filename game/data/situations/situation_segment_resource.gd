class_name SituationSegmentResource
extends Resource

## One 5W1H segment describing part of a situation.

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
