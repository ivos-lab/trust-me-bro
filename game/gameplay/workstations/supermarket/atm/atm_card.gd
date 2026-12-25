class_name AtmCard
extends TextureRect

## The cash card that covers the code on the ATM screen.
##
## It follows the finger that grabbed it and slides back over the code when that finger lets go.
## It listens to touches, not to the mouse, so a thumb still resting on a key cannot block it.

signal drag_started
signal dropped

const RETURN_SEC := 0.25
const NO_FINGER := -1

var _finger_index := NO_FINGER
# Where on the card the finger landed, so the card does not jump to the finger.
var _grab_point: Vector2
var _home_position: Vector2
var _return_tween: Tween


func _ready() -> void:
	_home_position = position
	gui_input.connect(_on_gui_input)


## Lets go of the card and puts it back over the code at once, without telling anyone.
func reset() -> void:
	_finger_index = NO_FINGER
	_stop_return()
	position = _home_position


func is_held() -> bool:
	return _finger_index != NO_FINGER


func get_home_position() -> Vector2:
	return _home_position


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not is_held():
			_start_drag(event)
		elif not event.pressed and event.index == _finger_index:
			_drop()
	elif event is InputEventScreenDrag and event.index == _finger_index:
		position += event.position - _grab_point


func _start_drag(touch: InputEventScreenTouch) -> void:
	_stop_return()
	_finger_index = touch.index
	_grab_point = touch.position
	drag_started.emit()


# The slide must never overshoot, because the code would show on the other side of the card.
func _drop() -> void:
	_finger_index = NO_FINGER
	_return_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_return_tween.tween_property(self, ^"position", _home_position, RETURN_SEC)
	dropped.emit()


func _stop_return() -> void:
	if _return_tween != null:
		_return_tween.kill()
