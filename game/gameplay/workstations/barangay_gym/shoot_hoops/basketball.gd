class_name Basketball
extends TextureRect

## The ball the player flicks at the hoop.
##
## It only knows how to follow the finger, read a flick and move. The minigame decides whether the
## shot goes in. Every point is the ball's center, measured from the top left of its parent.

## Slope is how far the flick went sideways for each pixel it went up.
signal flicked(slope: float)
signal flick_failed
signal reached_hoop
signal landed
signal returned

# Wider than the ball, so a thumb that lands beside it still picks it up.
const TOUCH_RADIUS_PX := 160.0
# Shorter than this is a tap or a slip, not a flick.
const MIN_FLICK_PX := 35.0
# The ball leans toward the finger instead of following it all the way.
const LEAN := 0.6
const MAX_LEAN_DOWN_PX := 30.0
const FLIGHT_SEC := 0.6
const ARC_HEIGHT_PX := 210.0
# The ball shrinks as it flies away from the player.
const SCALE_AT_HOOP := 0.5
const SPIN_RAD := 4.2
const GRAVITY_PX := 1_500.0
const FLOOR_Y := 560.0
const RETURN_SEC := 0.4
const RETURN_HOP_PX := 45.0
const SETTLE_SEC := 0.15
# Lifts the ball over the net and rim until it drops through them.
const IN_FRONT_Z_INDEX := 1

var _can_flick := false
var _is_dragging := false
var _spot: Vector2
var _finger_start: Vector2
# The lowest point the finger reached, so pulling back before a flick does not weaken it.
var _flick_start: Vector2
var _tween: Tween


func _ready() -> void:
	pivot_offset = size / 2.0
	gui_input.connect(_on_gui_input)


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2.0) <= TOUCH_RADIUS_PX


## Puts the ball on the ground at once, ready to be flicked.
func rest_at(spot: Vector2) -> void:
	stop()
	_spot = spot
	set_center(spot)
	scale = Vector2.ONE
	rotation = 0.0
	z_index = IN_FRONT_Z_INDEX
	_can_flick = true


## Lets go of the ball and freezes it where it is.
func stop() -> void:
	_can_flick = false
	_is_dragging = false
	if _tween != null:
		_tween.kill()


## Throws the ball in an arc and sends reached_hoop at the end of it.
func shoot_to(target: Vector2) -> void:
	stop()
	_tween = create_tween().set_parallel()
	_tween.tween_method(_fly.bind(get_center(), target), 0.0, 1.0, FLIGHT_SEC)
	_tween.tween_property(self, ^"scale", Vector2.ONE * SCALE_AT_HOOP, FLIGHT_SEC)
	_tween.tween_property(self, ^"rotation", -SPIN_RAD, FLIGHT_SEC)
	_tween.chain().tween_callback(reached_hoop.emit)


## Lets the ball fall behind the net and sends landed when it reaches the ground.
func fall(velocity: Vector2) -> void:
	stop()
	z_index = 0
	var height := FLOOR_Y - get_center().y
	var fall_sec := (sqrt(velocity.y ** 2 + 2.0 * GRAVITY_PX * height) - velocity.y) / GRAVITY_PX
	_tween = create_tween()
	_tween.tween_method(_drop.bind(get_center(), velocity), 0.0, fall_sec, fall_sec)
	_tween.tween_callback(landed.emit)


## Bounces the ball back to the player, ready for the next flick.
func return_to(spot: Vector2) -> void:
	stop()
	z_index = IN_FRONT_Z_INDEX
	_tween = create_tween().set_parallel()
	_tween.tween_method(_bounce.bind(get_center(), spot), 0.0, 1.0, RETURN_SEC)
	_tween.tween_property(self, ^"scale", Vector2.ONE, RETURN_SEC)
	_tween.tween_property(self, ^"rotation", 0.0, RETURN_SEC)
	_tween.chain().tween_callback(_finish_return.bind(spot))


func can_flick() -> bool:
	return _can_flick


func get_center() -> Vector2:
	return position + size / 2.0


func set_center(center: Vector2) -> void:
	position = center - size / 2.0


func _fly(progress: float, from: Vector2, to: Vector2) -> void:
	var lift := 4.0 * ARC_HEIGHT_PX * progress * (1.0 - progress)
	set_center(from.lerp(to, progress) + Vector2.UP * lift)


func _drop(seconds: float, from: Vector2, velocity: Vector2) -> void:
	set_center(from + velocity * seconds + Vector2.DOWN * GRAVITY_PX * seconds ** 2 / 2.0)


func _bounce(progress: float, from: Vector2, to: Vector2) -> void:
	var lift := RETURN_HOP_PX * absf(sin(progress * TAU)) * (1.0 - progress / 2.0)
	set_center(from.lerp(to, progress) + Vector2.UP * lift)


func _finish_return(spot: Vector2) -> void:
	rest_at(spot)
	returned.emit()


# Touches arrive here as mouse events, because Godot emulates the mouse from touch.
func _on_gui_input(event: InputEvent) -> void:
	if not _can_flick:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start_drag(event.global_position)
		elif _is_dragging:
			_release(event.global_position)
	elif event is InputEventMouseMotion and _is_dragging:
		_follow_finger(event.global_position)


func _start_drag(finger: Vector2) -> void:
	if _tween != null:
		_tween.kill()
	_is_dragging = true
	_finger_start = finger
	_flick_start = finger


func _follow_finger(finger: Vector2) -> void:
	if finger.y > _flick_start.y:
		_flick_start = finger
	var lean := (finger - _finger_start) * LEAN
	lean.y = minf(lean.y, MAX_LEAN_DOWN_PX)
	set_center(_spot + lean)


func _release(finger: Vector2) -> void:
	_is_dragging = false
	var flick := finger - _flick_start
	if -flick.y < MIN_FLICK_PX:
		_settle()
		flick_failed.emit()
		return

	flicked.emit(flick.x / -flick.y)


func _settle() -> void:
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, ^"position", _spot - size / 2.0, SETTLE_SEC)
