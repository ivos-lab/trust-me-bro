class_name PostOption

## One post a player can pick at a workstation, as the post list shows it.
##
## Built on each phone from its own feed. It never carries factuality, so it is safe on any phone.

var post_id: StringName
var label: String
## True when this player saved the post. Saving itself belongs to the saved-posts feature.
var is_saved: bool


func _init(p_post_id: StringName, p_label: String, p_is_saved: bool = false) -> void:
	post_id = p_post_id
	label = p_label
	is_saved = p_is_saved
