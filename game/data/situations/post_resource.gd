class_name PostResource
extends Resource

## One post inside a situation, including host-only factuality.

enum Factuality {
	TRUE,
	FALSE,
	LACKS_EVIDENCE,
}

## post_<three digits>, unique across the situation's posts and peddler_fakes.
## Phones receive it, so its number must never hint who posted it.
@export var id: StringName
@export var source: String  # name of source
@export var posted_at: String
@export var segment: SituationSegmentResource.Segment  # who, what etch
@export var text: String  # name of who, detail of what etch
@export var likes: int  # number of likes
@export var shares: int  # number of shares
@export var comments: Array[CommentResource]
@export var factuality: Factuality
