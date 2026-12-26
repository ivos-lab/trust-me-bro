class_name BlueRedBar
extends MarginContainer

## Shows which side is ahead. Blue grows from the left and red from the right.

# Long enough to see which way it moved.
const MOVE_SEC := 0.4

var _move_tween: Tween

@onready var _bar: ProgressBar = %Bar


## Blue share goes from 0 to 100, as BlueRedBarRules counts it.
func move_to(blue_share: int) -> void:
	if _move_tween != null:
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_move_tween.tween_property(_bar, "value", blue_share, MOVE_SEC)
