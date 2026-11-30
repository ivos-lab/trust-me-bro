extends Resource
class_name PostResource

## The .tres files store these as numbers. Add new values at the end only.
enum Factuality {
	TRUE,
	FALSE,
	LACKS_EVIDENCE,
}

@export var source: String # name of source
@export var posted_at: String
@export var segment: SituationSegmentResource.Segment # who, what etch
@export var detail: String # name of who, detail of what etch
@export var likes: int # number of likes
@export var factuality: Factuality
