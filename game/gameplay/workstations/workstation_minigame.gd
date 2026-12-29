@abstract class_name WorkstationMinigame
extends Control

## Base control for a workstation's playable check minigame.
##
## Subclasses implement only their own gameplay and emit completed when finished.
## MinigameScreen owns the shared backdrop, close button, and lifecycle cleanup.

# Emitted by subclasses when the player finishes the activity.
@warning_ignore("unused_signal")
signal completed


## Resets the minigame for a fresh attempt and enables player input.
@abstract func start() -> void


## Cancels pending tweens/timers, clears active gestures, and blocks input.
## Must be safe to call before completion, during animations, or multiple times.
@abstract func stop() -> void
