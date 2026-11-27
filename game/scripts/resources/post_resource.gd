extends Resource
class_name PostResource

enum Veracity {
	TRUE,
	FALSE,
	UNDECIDED
}

enum Segment {
	WHO,
	WHAT,
	WHEN,
	WHERE,
	WHY,
	HOW
}

@export var author: String
@export var posted_at: String
@export var segment: Segment
@export var detail: String
@export var likes: int
@export var veracity: Veracity
