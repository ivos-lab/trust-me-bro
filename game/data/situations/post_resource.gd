class_name PostResource
extends Resource

enum Factuality {
	TRUE,
	FALSE,
	LACKS_EVIDENCE,
}

@export var source: String  # name of source
@export var posted_at: String
@export var segment: SituationSegmentResource.Segment  # who, what etch
@export var text: String  # name of who, detail of what etch
@export var likes: int  # number of likes
@export var shares: int  # number of shares
@export var comments: Array[CommentResource]
@export var factuality: Factuality

### Used for the workstation checks

var id: StringName
