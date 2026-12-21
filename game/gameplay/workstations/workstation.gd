@abstract class_name Workstation
extends Node2D

## A workstation on the map. It shows a check and reports what the player does.
##
## Runs on every phone, so it never computes a result. It emits signals, and whoever runs the
## match answers with open_activity(), show_activity_result(), close_activity() or show_refusal(). Each workstation
## extends this and builds its own activity.
##
## A check starts with the post list: the parent passes in the posts with set_post_options(), the
## workstation calls open_post_list(), and picking a post requests the check. Every workstation
## scene must have a PostList node with the unique name %PostList.

signal check_requested(workstation_id: StringName, post_id: StringName)
signal activity_finished(workstation_id: StringName)
signal check_cancelled(workstation_id: StringName)

@export var workstation_id: StringName

var _post_options: Array[PostOption] = []
var _post_list: PostList

## Shows the activity for the post the player is now checking.
@abstract func open_activity(p_post_label: String) -> void

## Shows the player-visible result of a finished check.
@abstract func show_activity_result(p_result: WorkstationResult) -> void

## Hides the activity and any result.
@abstract func close_activity() -> void

## Shows a refusal message to the player.
@abstract func show_refusal(p_message: String) -> void


## The parent passes in the posts this player can pick. Never includes factuality.
func set_post_options(p_options: Array[PostOption]) -> void:
	_post_options = p_options.duplicate()
	var post_list := _get_post_list()
	if post_list.visible:
		post_list.show_options(_post_options)


## Call from the workstation's open button. Picking a post requests a check.
func open_post_list() -> void:
	_get_post_list().show_options(_post_options)


## Asks the host to start a check on one post. The post list calls this when a post is picked.
func request_check(p_post_id: StringName) -> void:
	check_requested.emit(workstation_id, p_post_id)


## Call when the player finishes the check's gesture.
func finish_activity() -> void:
	activity_finished.emit(workstation_id)


## Call from the workstation's Cancel or Close button.
func cancel_check() -> void:
	check_cancelled.emit(workstation_id)


## Override to react when the player backs out of the post list without picking a post.
func _on_post_list_cancelled() -> void:
	pass


func _get_post_list() -> PostList:
	if _post_list == null:
		_post_list = get_node("%PostList") as PostList
		assert(
			_post_list != null, "Workstation %s needs a PostList named %%PostList." % workstation_id
		)
		_post_list.post_picked.connect(request_check)
		_post_list.cancelled.connect(_on_post_list_cancelled)
	return _post_list
