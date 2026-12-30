@abstract class_name RecordView
extends Control

## Base control for a workstation's own record presentation.
##
## Each workstation builds its own scene extending this (for example, a corkboard notice or a
## talking carabao speech bubble) and renders only public fields from to_public_dict().
## Keep the root transparent, size content inside the fixed 684 x 584 RecordSlot (leaving ~96 px
## at the bottom for Tear · N), and pass the 1600 x 720 backdrop via WorkstationShell.open().

## Renders one public record dictionary inside this workstation's view.
@abstract func show_record(record: Dictionary) -> void


## Optional exit animation played when this record is torn.
## Return a Tween so RecordSlot waits before showing the torn card, or null for the default fold.
func play_tear_animation() -> Tween:
	return null
