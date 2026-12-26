class_name PostOption

## One post a player can pick at a workstation, as the post list shows it.
##
## Built on each phone from its own feed. FeedPost never carries factuality, so this is safe on
## any phone.

var post: FeedPost
## True when this player saved the post. Saving itself belongs to the saved-posts feature.
var is_saved: bool


func _init(p_post: FeedPost, p_is_saved: bool = false) -> void:
	post = p_post
	is_saved = p_is_saved
