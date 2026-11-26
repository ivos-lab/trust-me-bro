## What one check at a workstation shows about one post.
##
## GREEN backs the post, RED shows it is wrong, and YELLOW does not settle it.
## Built on the host. Only the fields the player may see are sent to their phone.
class_name WorkstationResult
extends RefCounted

enum ResultType {
	GREEN,
	YELLOW,
	RED,
}

var color: ResultType
var post_id: StringName
var workstation_id: StringName
var source_label: String
var summary: String

var details: Dictionary = {}

## Host only: never sent to the checking player's phone, since it reveals the Peddler's move.
var interfered: bool = false
## True when the post closed during this check. The player sees the result but gives no verdict.
var post_closed: bool = false


func _init(
	p_post_id: StringName,
	p_workstation_id: StringName,
	p_source_label: String,
	p_summary: String,
	p_color: ResultType
) -> void:
	post_id = p_post_id
	workstation_id = p_workstation_id
	source_label = p_source_label
	summary = p_summary
	color = p_color
