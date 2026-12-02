class_name WorkstationState

## Tracks active workstation checks and computes results for one match.
##
## Host only, one per match, never sent to a phone. Each player has at most one active check;
## starting a new one replaces the old one. A closed post takes no new checks, while a check
## already running still finishes with result.post_closed set to true.

signal post_closed(post_id: StringName, player_ids: Array[StringName])

var _active_check_by_player_id: Dictionary[StringName, _ActiveCheck] = {}
var _check_by_workstation_id: Dictionary[StringName, WorkstationCheck] = {}


func _init(p_checks: Array[WorkstationCheck] = []) -> void:
	for check: WorkstationCheck in p_checks:
		register_check(check)


func register_check(p_check: WorkstationCheck) -> void:
	_check_by_workstation_id[p_check.workstation_id] = p_check


func start_check(p_player_id: StringName, p_workstation_id: StringName, p_post: PostResource) -> bool:

	# Stop if the post does not exist or is closed
	if p_post == null or p_post.is_closed:
		return false

	# Stop if the workstation does not exist in the _check_by_workstation_id dictionary
	if not _check_by_workstation_id.has(p_workstation_id):
		return false

	# Create a new active check for the player
	_active_check_by_player_id[p_player_id] = _ActiveCheck.new(p_workstation_id, p_post)
	return true


func finish_check(p_player_id: StringName, p_now: float) -> WorkstationResult:

	# Stop if the player does not have an active check for this workstation
	var active: _ActiveCheck = _active_check_by_player_id.get(p_player_id, null)
	if active == null:
		return null

	# Remove the active check for the player
	end_check(p_player_id)

	# Compute the result of the check, return early if the check is not found
	var check: WorkstationCheck = _check_by_workstation_id.get(active.workstation_id, null)
	if check == null:
		return null

	# Compute the result of the check
	var result: WorkstationResult = check._compute_result(active.post, p_now)
	if result == null:
		return null

	# Set the post closed flag in the result
	result.post_closed = active.post.is_closed
	return result


func end_check(p_player_id: StringName) -> void:
	_active_check_by_player_id.erase(p_player_id)


func close_post(p_post: PostResource) -> void:
	if p_post == null or p_post.is_closed:
		return
	p_post.is_closed = true
	post_closed.emit(p_post.id, get_player_ids_checking(p_post.id))


func get_post_id_checked_by(p_player_id: StringName) -> StringName:
	var active: _ActiveCheck = _active_check_by_player_id.get(p_player_id, null)
	return active.post.id if active != null else &""


func get_workstation_id_used_by(p_player_id: StringName) -> StringName:
	var active: _ActiveCheck = _active_check_by_player_id.get(p_player_id, null)
	return active.workstation_id if active != null else &""


func get_player_ids_checking(p_post_id: StringName) -> Array[StringName]:
	var player_ids: Array[StringName] = []
	for player_id: StringName in _active_check_by_player_id:
		if _active_check_by_player_id[player_id].post.id == p_post_id:
			player_ids.append(player_id)
	return player_ids


class _ActiveCheck:
	var workstation_id: StringName
	var post: PostResource

	func _init(p_workstation_id: StringName, p_post: PostResource) -> void:
		workstation_id = p_workstation_id
		post = p_post
