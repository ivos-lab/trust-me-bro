## A workstation on the map. It shows a check and reports what the player does.
##
## Runs on every phone, so it never computes a result. It emits signals, and whoever runs the
## match answers with open_activity(), show_result() or close_activity(). Each workstation
## extends this and builds its own activity.
@abstract
class_name Workstation
extends Node2D


signal check_requested(workstation_id: StringName)
signal activity_finished(workstation_id: StringName, activity_output: Dictionary)
signal check_cancelled(workstation_id: StringName)

@export var workstation_id: StringName


## Shows the activity for the post the player is now checking.
@abstract func open_activity(p_post_label: String) -> void


## Shows a result. Reads only the fields the player may see, never interfered or details.
@abstract func show_result(p_result: WorkstationResult) -> void


## Hides the activity and any result.
@abstract func close_activity() -> void


## Call from the workstation's Check button.
func request_check() -> void:
	check_requested.emit(workstation_id)


## Call when the player's gesture ends, with whatever the check needs to know.
func finish_activity(p_activity_output: Dictionary) -> void:
	activity_finished.emit(workstation_id, p_activity_output)


## Call from the workstation's Cancel or Close button.
func cancel_check() -> void:
	check_cancelled.emit(workstation_id)
