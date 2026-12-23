class_name BrownoutState

## Remembers the current brownout, which disabled power
## box and the cooldown

const COOLDOWN_SECONDS: float = 30.0
var _disabled_box_id: StringName = &""
var _cooldown_left: float = 0.0


func is_active() -> bool:
	return _disabled_box_id != &""


func start(box_id: StringName) -> bool:
	if box_id == &"" or is_active() or _cooldown_left > 0.0:
		return false

	_disabled_box_id = box_id
	_cooldown_left = COOLDOWN_SECONDS
	return true


func restore(box_id: StringName) -> bool:
	if not is_active():
		return false

	if _disabled_box_id != box_id:
		return false

	_disabled_box_id = &""
	return true


func advance_cooldown(seconds: float) -> void:
	_cooldown_left = max(0.0, _cooldown_left - seconds)
