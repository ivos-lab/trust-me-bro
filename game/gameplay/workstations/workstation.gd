@abstract class_name Workstation
extends Node2D

## A workstation on the map. It shows a check and reports what the player does.
##
## Runs on every phone, so it never computes a result. It emits signals, and whoever runs the
## match answers with open_activity(), show_investigation(), show_verdict_result(),
## close_activity(), or show_refusal().
## Each workstation extends this and builds its own activity.
##
## A check starts with the post list: the parent passes in the posts with set_post_options(), the
## workstation calls open_post_list(), and picking a post requests the check. Every workstation
## scene must have a PostList node with the unique name %PostList. Its screen goes in a CanvasLayer
## with layer 2, above the match's HUD and joystick.

signal check_requested(physical_id: StringName, post_id: StringName)
signal activity_finished(physical_id: StringName)
signal check_cancelled(physical_id: StringName)
signal verdict_given(physical_id: StringName, verdict: VerdictState.Verdict)
signal tear_requested(physical_id: StringName)

## This place on the map. No two workstations share it.
@export var physical_id: StringName
## What kind of workstation this is. Both pisonets use the same one, so they share checks.
@export var resource: WorkstationResource

var _post_options: Array[PostOption] = []
var _post_list: PostList

## Shows the activity for the post the player is now checking.
@abstract func open_activity(post_label: String) -> void

## Shows the player-visible result of a finished check.
@abstract func show_investigation(investigation_dict: Dictionary) -> void

## Shows the player's saved verdict and whether it was correct.
@abstract func show_verdict_result(
	verdict: VerdictState.Verdict, is_correct: bool, is_voted_out: bool
) -> void

## Hides the activity and any result.
@abstract func close_activity() -> void

## Shows why the host refused what the player just tried. Whatever is on screen stays.
@abstract func show_refusal(message: String) -> void


## The parent passes in the posts this player can pick. Never includes factuality.
## A list that is already open stays as it is, so its posts never move under the player's finger.
func set_post_options(options: Array[PostOption]) -> void:
	_post_options = options.duplicate()


## Call from the workstation's open button. Picking a post requests a check.
func open_post_list() -> void:
	_get_post_list().show_options(_post_options)


## Folds the post list away once the match has answered the pick. Call it after the next screen is
## up. Does nothing when no picked post is waiting.
func uncover_screen() -> void:
	if _post_list != null:
		_post_list.uncover()


## Asks the host to start a check on one post. The post list calls this when a post is picked.
func request_check(post_id: StringName) -> void:
	check_requested.emit(physical_id, post_id)


## Call when the player finishes the check's gesture.
func finish_activity() -> void:
	activity_finished.emit(physical_id)


## Call from the workstation's Cancel or Close button.
func cancel_check() -> void:
	check_cancelled.emit(physical_id)


## Call from the workstation's Share, Report, or Undecided button.
func give_verdict(verdict: VerdictState.Verdict) -> void:
	verdict_given.emit(physical_id, verdict)


## Call from the workstation's Tear button.
func request_tear() -> void:
	tear_requested.emit(physical_id)


## Override to show or hide the brownout. Every workstation is told, even one without power needs.
func show_power(_is_power_out: bool) -> void:
	pass


## Override to react when the player backs out of the post list without picking a post.
func _on_post_list_cancelled() -> void:
	pass


## Returns a post this workstation was given, or null. Use it to show the post beside its record.
func _find_post(post_id: StringName) -> FeedPost:
	for option: PostOption in _post_options:
		if option.post.id == post_id:
			return option.post
	return null


func _get_post_list() -> PostList:
	if _post_list == null:
		_post_list = get_node("%PostList")
		assert(
			_post_list != null, "Workstation %s needs a PostList named %%PostList." % physical_id
		)
		_post_list.post_picked.connect(request_check)
		_post_list.cancelled.connect(_on_post_list_cancelled)
	return _post_list
