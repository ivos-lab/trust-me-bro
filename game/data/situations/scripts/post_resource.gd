extends Resource
class_name PostResource

@export var source: String # name of source
@export var posted_at: String 
@export var segment: Situation.Segment # who, what etch
@export var detail: String # name of who, detail of what etch
@export var likes: int # number of likes
@export var factuality: Situation.Factuality
