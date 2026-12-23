# gdlint: disable=max-public-methods
# One place holds the whole state of one match; what players may do is in WorkstationRules.
class_name WorkstationState

## Tracks active workstation checks and computes results for one match.
##
## Host only, one per match, never sent to a phone. Each player has at most one active check;
## starting a new one replaces the old one. A result goes only to the player who ran the check,
## and no player's check limits another's: anyone can check any post at any time.

var _investigation_by_player: Dictionary[StringName, WorkstationInvestigation] = {}
var _check_by_workstation_id: Dictionary[StringName, WorkstationCheck] = {}
var _post_by_id: Dictionary[StringName, PostResource] = {}
var _workstation_by_physical_id: Dictionary[StringName, WorkstationResource] = {}

# States
var _brownout_state: BrownoutState = BrownoutState.new()
var _record_state: WorkstationRecordState = WorkstationRecordState.new()
var _verdict_state: VerdictState = VerdictState.new()

# --- Instantiation ---


func _init(checks: Array[WorkstationCheck] = [], posts: Array[PostResource] = []) -> void:
	for check: WorkstationCheck in checks:
		_register_check(check)
	for post: PostResource in posts:
		register_post(post)


func _register_check(check: WorkstationCheck) -> void:
	_check_by_workstation_id[check.workstation_id] = check


func register_post(post: PostResource) -> void:
	_post_by_id[post.id] = post


func register_workstation(
	physical_id: StringName, workstation_resource: WorkstationResource
) -> bool:
	if physical_id == &"" or physical_id in _workstation_by_physical_id:
		return false

	if workstation_resource == null or workstation_resource.workstation_id == &"":
		return false

	_workstation_by_physical_id[physical_id] = workstation_resource
	return true


# --- Minigame ---


func complete_minigame(player_id: StringName, found_record: WorkstationRecordResource) -> bool:
	var investigation := get_investigation(player_id)

	if investigation == null:
		return false

	return investigation.complete_minigame(found_record)


func cancel_minigame(player_id: StringName) -> bool:
	var investigation := get_investigation(player_id)
	if investigation == null:
		return false

	if investigation.current_phase != WorkstationInvestigation.Phase.MINIGAME:
		return false

	_investigation_by_player.erase(player_id)
	return true


func cancel_all_minigames() -> Array[StringName]:
	var cancelled_player_ids: Array[StringName] = []
	for player_id: StringName in get_investigating_player_ids():
		if cancel_minigame(player_id):
			cancelled_player_ids.append(player_id)
	return cancelled_player_ids


# --- Investigations ---


## Saves without checking. Call WorkstationRules.start_activity_check() instead.
func start_investigation(
	player_id: StringName, workstation_id: StringName, post_resource: PostResource
) -> void:
	_investigation_by_player[player_id] = WorkstationInvestigation.new(
		workstation_id, post_resource
	)


func tear_record(player_id: StringName) -> bool:
	var investigation := get_investigation(player_id)
	if investigation == null:
		return false

	var torn_record := investigation.record
	var was_fake := is_viewing_fake(player_id)

	if not investigation.tear_record():
		return false

	if was_fake:
		_record_state.remove_fake(investigation.workstation_id, investigation.post.id)
	else:
		_record_state.mark_torn(torn_record.id)

	for other: WorkstationInvestigation in _investigation_by_player.values():
		if other.record != torn_record:
			continue

		var is_same_place: bool = (
			other.workstation_id == investigation.workstation_id
			and other.post.id == investigation.post.id
		)

		if not was_fake or is_same_place:
			other.tear_record()

	return true


func is_viewing_fake(player_id: StringName) -> bool:
	var investigation := get_investigation(player_id)
	if investigation == null or investigation.record == null:
		return false

	return (
		_record_state.get_active_fake(investigation.workstation_id, investigation.post.id)
		== investigation.record
	)


func complete_activity_check(player_id: StringName, now: float) -> WorkstationResult:
	var investigation := get_investigation(player_id)
	if investigation == null:
		return null

	end_activity_check(player_id)

	var check: WorkstationCheck = _check_by_workstation_id.get(investigation.workstation_id, null)
	if check == null:
		return null

	var result: WorkstationResult = check._compute_result(investigation.post, now)
	if result == null:
		return null

	result.segment = investigation.post.segment
	return result


func end_activity_check(player_id: StringName) -> void:
	_investigation_by_player.erase(player_id)


# --- Host handover ---


## Returns everything the next host needs, as IDs only. Unfinished minigames are left out,
## because a handover stops them.
func to_backup() -> Dictionary:
	var investigation_by_player: Dictionary = {}
	for player_id: StringName in _investigation_by_player:
		var investigation := _investigation_by_player[player_id]
		if investigation.current_phase != WorkstationInvestigation.Phase.MINIGAME:
			investigation_by_player[player_id] = investigation.to_backup()
	return {
		"investigation_by_player": investigation_by_player,
		"records": _record_state.to_backup(),
		"closed_post_keys": _verdict_state.to_backup(),
		"brownout": _brownout_state.to_backup(),
	}


## New host only. Call after registering the posts, so the investigations can find theirs.
## find_record takes a record id and returns that record, or null when the situation has none.
func restore_backup(backup: Dictionary, find_record: Callable) -> void:
	_record_state.restore_backup(backup.get("records", {}), find_record)
	_verdict_state.restore_backup(backup.get("closed_post_keys", []))
	_brownout_state.restore_backup(backup.get("brownout", {}))

	var investigation_by_player: Dictionary = backup.get("investigation_by_player", {})
	for player_id: StringName in investigation_by_player:
		var investigation_backup: Dictionary = investigation_by_player[player_id]
		var investigation := WorkstationInvestigation.from_backup(
			investigation_backup,
			get_post(investigation_backup["post_id"]),
			find_record.call(investigation_backup["record_id"])
		)
		if investigation != null:
			_investigation_by_player[player_id] = investigation


# --- Utilities ---


func get_workstation_resource(physical_id: StringName) -> WorkstationResource:
	return _workstation_by_physical_id.get(physical_id, null)


func get_post_label(post_id: StringName) -> String:
	var post: PostResource = get_post(post_id)
	return '%s: "%s"' % [post.source, post.text] if post != null else ""


func get_post(post_id: StringName) -> PostResource:
	return _post_by_id.get(post_id, null)


func get_workstation_id_used_by(player_id: StringName) -> StringName:
	var investigation: WorkstationInvestigation = get_investigation(player_id)
	return investigation.workstation_id if investigation != null else &""


func get_investigation(player_id: StringName) -> WorkstationInvestigation:
	return _investigation_by_player.get(player_id, null)


func get_brownout_state() -> BrownoutState:
	return _brownout_state


func get_record_state() -> WorkstationRecordState:
	return _record_state


func get_investigating_player_ids() -> Array[StringName]:
	return _investigation_by_player.keys()


## Finds a workstation by its shared ID, such as "pisonet".
func get_workstation_by_shared_id(workstation_id: StringName) -> WorkstationResource:
	for workstation: WorkstationResource in _workstation_by_physical_id.values():
		if workstation.workstation_id == workstation_id:
			return workstation

	return null


func get_verdict_state() -> VerdictState:
	return _verdict_state
