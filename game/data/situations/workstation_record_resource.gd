@abstract class_name WorkstationRecordResource
extends Resource

## One workstation record, genuine or fake, that can apply to several posts.
## Each workstation extends this with the fields its own screen shows.

const SEGMENT_NOT_SET := -1

## <workstation_id>_<three digits>, numbered across genuine and fake records together.
## Phones receive it, so it must never hint that a record is fake.
@export var id: StringName
## One of WorkstationIds.ALL.
@export var workstation_id: StringName
@export var title: String
@export_multiline var body: String

@export_group("Host only")
## Ids of the posts this record is about, from the situation's posts or peddler_fakes.
@export var related_post_ids: Array[StringName]
## A note for authors. Never used to find a record. Values match SituationSegmentResource.Segment.
@export_enum("Not set:-1", "Who:0", "What:1", "When:2", "Where:3", "Why:4", "How:5")
var segment: int = SEGMENT_NOT_SET


func is_about(post: PostResource) -> bool:
	return related_post_ids.has(post.id)


## Returns a message naming the first broken field, or "" when the record is complete.
## A workstation overrides this to check its own fields; SituationLoader checks the shared ones.
func find_problem() -> String:
	return ""


## The only shape of a record that may be sent to phones.
## A workstation overrides this, calls super(), and adds only the fields its screen shows.
func to_public_dict() -> Dictionary:
	return {
		"id": id,
		"workstation_id": workstation_id,
		"title": title,
		"body": body,
	}
