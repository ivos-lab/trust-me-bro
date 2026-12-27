class_name BlueRedBar
extends MarginContainer

## Shows which side is ahead. Blue grows from the left and red from the right. The lizard of the
## side that gained bursts out of its icon.

# Long enough to see which way it moved.
const MOVE_SEC := 0.4
# The lizard crouches first, so the bar moves as it leaps.
const CROUCH_SEC := 0.1

var _blue_percent := BlueRedBarRules.START_BLUE_PERCENT
var _move_tween: Tween

@onready var _bar: ProgressBar = %Bar
@onready var _citizens_burst: AnimationPlayer = %CitizensBurst
@onready var _peddler_burst: AnimationPlayer = %PeddlerBurst


## 0 is all red and 100 is all blue, as BlueRedBarRules counts it.
func show_blue_percent(blue_percent: int) -> void:
	var burst := _citizens_burst if blue_percent > _blue_percent else _peddler_burst
	_blue_percent = blue_percent
	burst.stop()
	burst.play(&"burst")
	if _move_tween != null:
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_move_tween.tween_property(_bar, "value", blue_percent, MOVE_SEC).set_delay(CROUCH_SEC)
