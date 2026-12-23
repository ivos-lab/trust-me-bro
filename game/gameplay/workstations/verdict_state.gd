class_name VerdictState

## Remembers which posts each player has already given a verdict on.

enum Verdict { SHARE, REPORT, UNDECIDED }

var _closed_post_keys: Dictionary[String, bool] = {}


func close_post(player_id: StringName, post_id: StringName) -> void:
	var post_key: StringName = _create_post_key(player_id, post_id)
	_closed_post_keys[post_key] = true


func is_post_closed(player_id: StringName, post_id: StringName) -> bool:
	var post_key: StringName = _create_post_key(player_id, post_id)
	return _closed_post_keys.has(post_key)


## Returns the closed posts for the next host.
func to_backup() -> Array:
	return _closed_post_keys.keys()


func restore_backup(closed_post_keys: Array) -> void:
	for post_key: String in closed_post_keys:
		_closed_post_keys[post_key] = true


## Create a Post Key from a player ID and post ID.
func _create_post_key(player_id: StringName, post_id: StringName) -> StringName:
	return &"%s:%s" % [player_id, post_id]
