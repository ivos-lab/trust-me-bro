@abstract
class_name Workstation
extends Node2D

## A workstation on the map. It shows a check and reports what the player does.
##
## Runs on every phone, so it never computes a result. It emits signals, and whoever runs the
## match answers with open_activity(), show_activity_result(), close_activity() or show_refusal(). Each workstation
## extends this and builds its own activity.

signal check_requested(workstation_id: StringName, post_id: StringName)
signal activity_finished(workstation_id: StringName)
signal check_cancelled(workstation_id: StringName)

@export var workstation_id: StringName


## Shows the activity for the post the player is now checking.
@abstract func open_activity(p_post_label: String) -> void

## Shows the player-visible result of a finished check.
@abstract func show_activity_result(p_result: WorkstationResult) -> void


## Hides the activity and any result.
@abstract func close_activity() -> void

## Shows a refusal message to the player.
@abstract func show_refusal(p_message: String) -> void


## Call from the workstation's Check button.
func request_check(p_post_id: StringName) -> void:
	check_requested.emit(workstation_id, p_post_id)


## Call when the player finishes the check's gesture.
func finish_activity() -> void:
	activity_finished.emit(workstation_id)


## Call from the workstation's Cancel or Close button.
func cancel_check() -> void:
	check_cancelled.emit(workstation_id)
