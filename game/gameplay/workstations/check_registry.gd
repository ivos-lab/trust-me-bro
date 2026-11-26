## Who is checking which post during a match.
##
## One per match, owned by the host. A player has at most one check at a time,
## many players can check the same post, and a closed post takes no new checks.
class_name CheckRegistry
extends RefCounted


signal post_closed(post_id: StringName, player_ids: Array[StringName])

var _post_id_by_player_id: Dictionary[StringName, StringName] = {}
var _post_ids_closed: Dictionary[StringName, bool] = {}


func start_check(p_player_id: StringName, p_post_id: StringName) -> bool:
	if _post_ids_closed.has(p_post_id):
		return false
	_post_id_by_player_id[p_player_id] = p_post_id
	return true


func end_check(p_player_id: StringName) -> void:
	_post_id_by_player_id.erase(p_player_id)


func get_post_id_checked_by(p_player_id: StringName) -> StringName:
	return _post_id_by_player_id.get(p_player_id, &"")


func get_player_ids_checking(p_post_id: StringName) -> Array[StringName]:
	return _post_id_by_player_id.keys().filter(
		func(player_id: StringName) -> bool:
			return _post_id_by_player_id[player_id] == p_post_id
	)


func close_post(p_post_id: StringName) -> void:
	if _post_ids_closed.has(p_post_id):
		return
	_post_ids_closed[p_post_id] = true
	post_closed.emit(p_post_id, get_player_ids_checking(p_post_id))


func is_post_closed(p_post_id: StringName) -> bool:
	return _post_ids_closed.has(p_post_id)
