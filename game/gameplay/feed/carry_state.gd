class_name CarryState

## Pure client-local state for the one post a player is currently carrying.

var _carried_post_id: StringName = &""


func carry(post_id: StringName, is_closed: bool = false) -> bool:
	if is_closed or String(post_id).strip_edges().is_empty():
		return false
	if _carried_post_id == post_id:
		return false
	_carried_post_id = post_id
	return true


func drop() -> bool:
	if _carried_post_id == &"":
		return false
	_carried_post_id = &""
	return true


func clear_if_matches(post_id: StringName) -> bool:
	if _carried_post_id == &"" or _carried_post_id != post_id:
		return false
	_carried_post_id = &""
	return true


func reconcile(landed_post_ids: Array[StringName], closed_post_ids: Array[StringName]) -> bool:
	if _carried_post_id == &"":
		return false
	if not landed_post_ids.has(_carried_post_id) or closed_post_ids.has(_carried_post_id):
		_carried_post_id = &""
		return true
	return false


func get_carried_post_id() -> StringName:
	return _carried_post_id


func has_carried_post() -> bool:
	return _carried_post_id != &""


func is_carrying(post_id: StringName) -> bool:
	return _carried_post_id != &"" and _carried_post_id == post_id
