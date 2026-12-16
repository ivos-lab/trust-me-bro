class_name PostListItem
extends Button

## One post in a workstation's post list. Tapping it picks that post.
##
## Everything a row shows about a post lives here, so new post details only change this file
## and its scene.

signal picked(post_id: StringName)

var _post_id: StringName


func _ready() -> void:
	pressed.connect(func() -> void: picked.emit(_post_id))


func show_option(p_option: PostOption) -> void:
	_post_id = p_option.post_id
	text = ("Saved · %s" % p_option.label) if p_option.is_saved else p_option.label
