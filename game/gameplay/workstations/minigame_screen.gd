class_name MinigameScreen
extends Control

## Shared overlay frame that hosts one WorkstationMinigame at a time.
##
## Owns the blocking backdrop, safe-area close button, and fold animations so
## each workstation only implements its own gameplay inside a WorkstationMinigame.

## Emitted when the player taps the shared close button.
signal close_pressed
## Emitted when the mounted minigame emits completed.
signal activity_completed

var _current_activity: WorkstationMinigame
var _exit_tween: Tween

@onready var _screen: Control = %Screen
@onready var _activity_slot: Control = %ActivitySlot
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_close_button.button_down.connect(UiMotion.press_button.bind(_close_button))
	_close_button.pressed.connect(close_pressed.emit)

	_screen.visible = false


## Mounts and starts activity, taking ownership and freeing it on close.
## It is in place at once, because the post list folding away is what reveals it.
func open(activity: WorkstationMinigame) -> void:
	if activity == null:
		push_error("MinigameScreen.open() received a null activity.")
		return

	close()

	_current_activity = activity
	_activity_slot.add_child(activity)
	activity.completed.connect(activity_completed.emit)
	_screen.visible = true
	# An earlier close_animated() leaves the slot hidden.
	_activity_slot.show()
	activity.start()


## Immediately stops, disconnects, and frees the mounted activity and hides the screen.
func close() -> void:
	if _exit_tween != null:
		_exit_tween.custom_step(UiMotion.FINISH_SEC)
	else:
		_clear_screen()


## Stops and disconnects immediately, then folds the activity out before freeing it.
func close_animated() -> void:
	if _current_activity == null or _exit_tween != null:
		return

	_current_activity.stop()
	_current_activity.completed.disconnect(activity_completed.emit)

	_exit_tween = UiMotion.fold_out(_activity_slot)
	_exit_tween.finished.connect(_clear_screen)
	_screen.visible = true


func _clear_screen() -> void:
	_exit_tween = null
	_screen.visible = false

	if _current_activity == null:
		return

	_current_activity.stop()
	if _current_activity.completed.is_connected(activity_completed.emit):
		_current_activity.completed.disconnect(activity_completed.emit)

	_current_activity.queue_free()
	_current_activity = null
