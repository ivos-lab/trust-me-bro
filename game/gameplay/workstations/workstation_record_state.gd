class_name WorkstationRecordState

## Remembers which records each player has seen and which genuine records are torn.

# Genuine Records
var _seen_keys: Dictionary[String, bool] = {}
var _torn_record_ids: Dictionary[StringName, bool] = {}

# Variables for Peddler logic
var _active_fake_by_key: Dictionary[String, WorkstationRecordResource] = {}
var _blocked_post_ids: Dictionary[StringName, bool] = {}


func mark_seen(player_id: StringName, post_id: StringName, record_id: StringName) -> void:
	var seen_key: StringName = _create_seen_key(player_id, post_id, record_id)
	_seen_keys[seen_key] = true


func has_seen(player_id: StringName, post_id: StringName, record_id: StringName) -> bool:
	var seen_key: StringName = _create_seen_key(player_id, post_id, record_id)
	return _seen_keys.has(seen_key)


func mark_torn(record_id: StringName) -> void:
	_torn_record_ids[record_id] = true


func is_torn(record_id: StringName) -> bool:
	return _torn_record_ids.has(record_id)


func restore_torn_records() -> void:
	_torn_record_ids.clear()


func plant_fake(
	workstation_id: StringName, post_id: StringName, fake: WorkstationRecordResource
) -> bool:
	var fake_key: StringName = _create_peddler_fake_key(workstation_id, post_id)

	if _blocked_post_ids.has(post_id) or _active_fake_by_key.has(fake_key):
		return false

	_active_fake_by_key[fake_key] = fake
	return true


func get_active_fake(workstation_id: StringName, post_id: StringName) -> WorkstationRecordResource:
	var fake_key: StringName = _create_peddler_fake_key(workstation_id, post_id)
	return _active_fake_by_key.get(fake_key, null)


func remove_fake(workstation_id: StringName, post_id: StringName) -> void:
	var fake_key: StringName = _create_peddler_fake_key(workstation_id, post_id)
	_active_fake_by_key.erase(fake_key)


func block_planting(post_id: StringName) -> void:
	_blocked_post_ids[post_id] = true


## Returns what the next host needs. Fake records are secret, so only the next host may get this.
func to_backup() -> Dictionary:
	var fake_id_by_key: Dictionary = {}
	for fake_key: String in _active_fake_by_key:
		fake_id_by_key[fake_key] = _active_fake_by_key[fake_key].id
	return {
		"seen_keys": _seen_keys.keys(),
		"torn_record_ids": _torn_record_ids.keys(),
		"fake_id_by_key": fake_id_by_key,
		"blocked_post_ids": _blocked_post_ids.keys(),
	}


## find_record takes a record id and returns that record, or null when the situation has none.
func restore_backup(backup: Dictionary, find_record: Callable) -> void:
	for seen_key: String in backup.get("seen_keys", []):
		_seen_keys[seen_key] = true
	for record_id: StringName in backup.get("torn_record_ids", []):
		_torn_record_ids[record_id] = true
	for post_id: StringName in backup.get("blocked_post_ids", []):
		_blocked_post_ids[post_id] = true

	var fake_id_by_key: Dictionary = backup.get("fake_id_by_key", {})
	for fake_key: String in fake_id_by_key:
		var fake: WorkstationRecordResource = find_record.call(fake_id_by_key[fake_key])
		if fake != null:
			_active_fake_by_key[fake_key] = fake


## Creates a seen key with the format:
## player_id|post_id|record_id
func _create_seen_key(player_id: StringName, post_id: StringName, record_id: StringName) -> String:
	return "%s|%s|%s" % [player_id, post_id, record_id]


## Creates a peddler fake key with the format:
## workstation_id|post_id
func _create_peddler_fake_key(
	workstation_id: StringName,
	post_id: StringName,
) -> String:
	return "%s|%s" % [workstation_id, post_id]
