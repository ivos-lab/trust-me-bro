## A post in the feed: one claim about one slot of a situation.
##
## Stand-in shaped like the team's situation diagram, until IV-71 [S-8] Situation data format
## and IV-79 [S-16] See posts as they land define the real post and how it is stored.
class_name Post
extends RefCounted


## The question a post answers about its situation.
enum Slot { WHO, WHAT, WHEN, WHERE, WHY, HOW }
enum Truth { TRUE, FALSE, UNSETTLED }

var id: StringName
var author: String
## Seconds since the match started.
var posted_at: float
## What the post claims for its slot, compared with that slot's truth_factor.
var content: String
var situation_id: StringName
var situation_slot: Slot
## Host only: the answer key. Never sent to a phone before the post is closed.
var truth: Truth
## Shown in the feed. Likes are never evidence.
var number_of_likes: int


func _init(
	p_id: StringName,
	p_author: String,
	p_posted_at: float,
	p_content: String,
	p_situation_id: StringName,
	p_situation_slot: Slot,
	p_truth: Truth,
	p_number_of_likes: int
) -> void:
	id = p_id
	author = p_author
	posted_at = p_posted_at
	content = p_content
	situation_id = p_situation_id
	situation_slot = p_situation_slot
	truth = p_truth
	number_of_likes = p_number_of_likes
