class_name SituationResource
extends Resource

## A complete situation with its claim, 5W1H segments, and posts.

@export var claim: String  # There's a virus outbreak etch
@export var segments: Array[SituationSegmentResource]
@export var posts: Array[PostResource]
