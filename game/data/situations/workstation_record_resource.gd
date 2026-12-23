@abstract class_name WorkstationRecordResource
extends Resource

## A workstation record that can apply to several posts. Each workstation extends this.

@export var id: StringName
@export var workstation_id: StringName
@export var title: String
@export_multiline var body: String

## Host only. Never send this to a phone.
@export var related_posts: Array[PostResource]


func is_about(post: PostResource) -> bool:
	return related_posts.has(post)


## The only fields a phone may receive.
func to_public_dict() -> Dictionary:
	return {
		"id": id,
		"workstation_id": workstation_id,
		"title": title,
		"body": body,
	}
