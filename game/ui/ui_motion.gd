class_name UiMotion

## Shared motion for buttons, cards, panels and drawers.
## A move changes only how a part is drawn. Its place in a container and its tap area stay the same.
## The speeds here match "Motion" in assets/STYLE.md, so change both together.

# Fold moves in steps, like paper stop motion.
const FOLD_STEP_SEC := 1.0 / 12.0
# Fraction of the distance from the left edge, with a small overshoot on arrival.
const SLIDE_IN_STEPS: Array[float] = [0.0, 0.42, 0.83, 1.03, 0.99, 1.0]
const SLIDE_OUT_STEPS: Array[float] = [1.0, 0.73, 0.3, 0.0]
# One step each: x is the height of the part, y is its tilt in degrees.
const FOLD_IN_STEPS: Array[Vector2] = [
	Vector2(0.07, -5.0),
	Vector2(0.45, -4.0),
	Vector2(0.86, 3.0),
	Vector2(1.1, 2.0),
	Vector2(0.96, -1.0),
	Vector2(1.0, 0.0),
]
const FOLD_OUT_STEPS: Array[Vector2] = [
	Vector2(0.7, 1.0),
	Vector2(0.32, 3.0),
	Vector2(0.07, 4.0),
]
const COVER_UP_STEPS: Array[Vector2] = [
	Vector2(0.2, -3.0),
	Vector2(0.55, -2.0),
	Vector2(0.85, 1.0),
	Vector2(1.02, 0.0),
]
const COVER_AWAY_STEPS: Array[Vector2] = [
	Vector2(0.8, 0.0),
	Vector2(0.45, 0.0),
	Vector2(0.2, 0.0),
	Vector2(0.05, 0.0),
]

const PRESS_SHRINK_SEC := 0.12
const PRESS_TILT_SEC := 0.08
const TURN_WAIT_SEC := 0.2
const TURN_SIDE_SEC := 0.05
# The gecko's second look: still for a moment, then one small tilt.
const TURN_STILL_SEC := 0.45
const TURN_LOOK_SEC := 0.11

const PIVOT_MIDDLE := Vector2(0.5, 0.5)
const PIVOT_BOTTOM := Vector2(0.5, 1.0)
const PIVOT_TOP := Vector2(0.5, 0.0)
const TWEEN_META := &"ui_motion_tween"
# Longer than any move, so one step of this size finishes it.
const FINISH_SEC := 60.0


## Dart. Connect it to the button's button_down signal.
static func press_button(button: Control) -> Tween:
	var tween := _start_move(button, PIVOT_MIDDLE)
	tween.tween_callback(_set_pose.bind(button, Vector2(0.86, 0.86), 0.0))
	tween.tween_interval(PRESS_SHRINK_SEC)
	tween.tween_callback(_set_pose.bind(button, Vector2.ONE, -5.0))
	tween.tween_interval(PRESS_TILT_SEC)
	tween.tween_callback(_set_pose.bind(button, Vector2.ONE, 0.0))
	return tween


## Dart. Calls show_other_side while the card is thin, so the player never sees the swap.
static func turn_card_over(card: Control, show_other_side: Callable) -> Tween:
	var tween := _start_move(card, PIVOT_MIDDLE)
	tween.tween_interval(TURN_WAIT_SEC)
	tween.tween_callback(_set_pose.bind(card, Vector2(0.4, 1.0), 0.0))
	tween.tween_interval(TURN_SIDE_SEC)
	tween.tween_callback(show_other_side)
	tween.tween_callback(_set_pose.bind(card, Vector2(0.5, 1.0), 0.0))
	tween.tween_interval(TURN_SIDE_SEC)
	tween.tween_callback(_set_pose.bind(card, Vector2.ONE, 0.0))
	tween.tween_interval(TURN_STILL_SEC)
	tween.tween_callback(_set_pose.bind(card, Vector2.ONE, -3.0))
	tween.tween_interval(TURN_LOOK_SEC)
	tween.tween_callback(_set_pose.bind(card, Vector2.ONE, 0.0))
	return tween


## Fold. Shows a panel, card or word, then its pieces one after another.
static func fold_in(whole: Control, pieces: Array[Control] = []) -> Tween:
	var tween := _start_move(whole, PIVOT_BOTTOM).set_parallel()
	var parts: Array[Control] = [whole]
	parts.append_array(pieces)
	for index: int in range(parts.size()):
		_prepare_part(parts[index], PIVOT_BOTTOM)
		_set_pose(parts[index], Vector2.ZERO, 0.0)
		_add_fold_steps(tween, parts[index], FOLD_IN_STEPS, index)
	whole.show()
	return tween


## Fold. The whole part leaves at once, faster than it came, and ends hidden.
## Its buttons ignore taps while it leaves, so a double tap runs an action once.
static func fold_out(whole: Control) -> Tween:
	var tween := _start_move(whole, PIVOT_BOTTOM).set_parallel()
	whole.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_add_fold_steps(tween, whole, FOLD_OUT_STEPS, 0)
	tween.chain().tween_interval(FOLD_STEP_SEC)
	tween.chain().tween_callback(_hide_part.bind(whole))
	return tween


## Drawers keep their full height and slide on the same beat as Fold.
static func slide_in_left(panel: Control) -> Tween:
	var tween := _start_move(panel, PIVOT_MIDDLE).set_parallel()
	panel.show()
	_add_slide_steps(tween, panel, SLIDE_IN_STEPS)
	return tween


static func slide_out_left(panel: Control) -> Tween:
	var tween := _start_move(panel, PIVOT_MIDDLE).set_parallel()
	panel.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_add_slide_steps(tween, panel, SLIDE_OUT_STEPS)
	tween.chain().tween_callback(_hide_part.bind(panel))
	tween.chain().tween_callback(panel.set.bind(&"offset_transform_position", Vector2.ZERO))
	return tween


## Fold. The cover fills the screen, calls show_next_screen behind it, then folds away.
static func change_screen(cover: Control, show_next_screen: Callable) -> Tween:
	var tween := _start_move(cover, PIVOT_BOTTOM).set_parallel()
	_set_pose(cover, Vector2.ZERO, 0.0)
	cover.show()
	_add_fold_steps(tween, cover, COVER_UP_STEPS, 0)
	tween.chain().tween_interval(FOLD_STEP_SEC)
	tween.chain().tween_callback(show_next_screen)
	tween.chain().tween_interval(FOLD_STEP_SEC)
	tween.chain().tween_callback(_prepare_part.bind(cover, PIVOT_TOP))
	_add_fold_steps(tween.chain(), cover, COVER_AWAY_STEPS, 0)
	tween.chain().tween_interval(FOLD_STEP_SEC)
	tween.chain().tween_callback(_hide_part.bind(cover))
	return tween


## Fold. The second half of change_screen(), for a full screen that already hides the next one.
## The next screen stays still and takes taps at once.
static func uncover_screen(cover: Control) -> Tween:
	var tween := _start_move(cover, PIVOT_TOP).set_parallel()
	cover.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_add_fold_steps(tween, cover, COVER_AWAY_STEPS, 0)
	tween.chain().tween_interval(FOLD_STEP_SEC)
	tween.chain().tween_callback(_hide_part.bind(cover))
	return tween


# A new move first finishes the one before it. Quick taps never leave a part halfway, and the
# side or screen that the earlier move had to show is still shown.
static func _start_move(part: Control, pivot_ratio: Vector2) -> Tween:
	if part.has_meta(TWEEN_META):
		var earlier_tween: Tween = part.get_meta(TWEEN_META)
		if earlier_tween.is_valid():
			earlier_tween.custom_step(FINISH_SEC)
	_prepare_part(part, pivot_ratio)
	var tween := part.create_tween()
	part.set_meta(TWEEN_META, tween)
	return tween


static func _prepare_part(part: Control, pivot_ratio: Vector2) -> void:
	part.offset_transform_enabled = true
	part.offset_transform_pivot_ratio = pivot_ratio


static func _add_slide_steps(tween: Tween, panel: Control, steps: Array[float]) -> void:
	var travel := panel.get_global_rect().end.x
	panel.offset_transform_position = Vector2.LEFT * travel * (1.0 - steps[0])
	for index: int in range(1, steps.size()):
		var offset := Vector2.LEFT * travel * (1.0 - steps[index])
		var move := panel.set.bind(&"offset_transform_position", offset)
		tween.tween_callback(move).set_delay(index * FOLD_STEP_SEC)


static func _add_fold_steps(
	tween: Tween, part: Control, steps: Array[Vector2], steps_to_wait: int
) -> void:
	for index: int in range(steps.size()):
		var step := steps[index]
		var pose := _set_pose.bind(part, Vector2(1.0, step.x), step.y)
		tween.tween_callback(pose).set_delay((index + steps_to_wait) * FOLD_STEP_SEC)


static func _set_pose(part: Control, pose_scale: Vector2, tilt_degrees: float) -> void:
	part.offset_transform_scale = pose_scale
	part.offset_transform_rotation = deg_to_rad(tilt_degrees)


static func _hide_part(part: Control) -> void:
	part.hide()
	part.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_set_pose(part, Vector2.ONE, 0.0)
