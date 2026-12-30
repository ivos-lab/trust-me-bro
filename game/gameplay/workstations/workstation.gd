@abstract class_name Workstation
extends Node2D

## A workstation on the map. It shows a check and reports what the player does.
##
## Runs on every phone, so it never computes a result. It emits signals, and whoever runs the
## match answers with open_activity(), show_investigation(), show_verdict_result(),
## close_activity(), or show_refusal().
## Each workstation extends this and builds its own activity.
##
## A check starts when the workstation calls open_check(): if the player carries an open post it
## requests a check right away, otherwise it opens the post list. The parent passes open posts with
## set_post_options() and the carried post with set_carried_post_id(). Every workstation scene must
## have a PostList node with the unique name %PostList. Its screen goes in a CanvasLayer with
## layer 2, above the match's HUD and joystick.

signal check_requested(physical_id: StringName, post_id: StringName)
signal activity_finished(physical_id: StringName)
signal check_cancelled(physical_id: StringName)
signal verdict_given(physical_id: StringName, verdict: VerdictState.Verdict)
signal tear_requested(physical_id: StringName)
signal post_picked_from_list(post_id: StringName)

## This place on the map. No two workstations share it.
@export var physical_id: StringName
## What kind of workstation this is. Both pisonets use the same one, so they share checks.
@export var resource: WorkstationResource

var _post_options: Array[PostOption] = []
var _carried_post_id: StringName = &""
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


## The parent passes in the post this player is carrying, or &"" when empty-handed.
func set_carried_post_id(post_id: StringName) -> void:
	_carried_post_id = post_id


## Returns the post this player is carrying, or &"" when empty-handed.
func get_carried_post_id() -> StringName:
	return _carried_post_id


## Call from the workstation's Use button.
## Every workstation calls open_check() when Use is tapped so future [S-33.x] workstations connect
## straight into Carry automatically. Checks the carried post directly when it is still open, or
## opens the post list otherwise.
func open_check() -> void:
	if _carried_post_id != &"" and _find_post(_carried_post_id) != null:
		request_check(_carried_post_id)
		return
	open_post_list()


## Call from the workstation's open button. Picking a post requests a check.
func open_post_list() -> void:
	_get_post_list().show_options(_post_options)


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


func _on_post_list_picked(post_id: StringName) -> void:
	post_picked_from_list.emit(post_id)
	request_check(post_id)


func _get_post_list() -> PostList:
	if _post_list == null:
		_post_list = get_node("%PostList")
		assert(
			_post_list != null, "Workstation %s needs a PostList named %%PostList." % physical_id
		)
		_post_list.post_picked.connect(_on_post_list_picked)
		_post_list.cancelled.connect(_on_post_list_cancelled)
	return _post_list
