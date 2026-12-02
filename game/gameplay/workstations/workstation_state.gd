class_name WorkstationState

## Tracks active workstation checks and computes results for one match.
##
## Host only, one per match, never sent to a phone. Each player has at most one active check;
## starting a new one replaces the old one. A closed post takes no new checks, while a check
## already running still finishes with result.post_closed set to true.

signal post_closed(post_id: StringName, player_ids: Array[StringName])

var _active_check_by_player_id: Dictionary[StringName, _ActiveCheck] = {}
var _check_by_workstation_id: Dictionary[StringName, WorkstationCheck] = {}
var _post_by_id: Dictionary[StringName, PostResource] = {}


func _init(p_checks: Array[WorkstationCheck] = [], p_posts: Array[PostResource] = []) -> void:
	for check: WorkstationCheck in p_checks:
		register_check(check)
	for post: PostResource in p_posts:
		register_post(post)


func register_check(p_check: WorkstationCheck) -> void:
	_check_by_workstation_id[p_check.workstation_id] = p_check

func register_post(p_post: PostResource) -> void:
	_post_by_id[p_post.id] = p_post

func start_activity_check(p_player_id: StringName, p_workstation_id: StringName, p_post_id: StringName) -> CheckRefusal:
	# Do a lookup for the post
	var post: PostResource = get_post(p_post_id)

	# Stop if the post does not exist
	if post == null:
		return CheckRefusal.new(CheckRefusal.Reason.POST_MISSING)

	# Stop if the post is closed
	if post.is_closed:
		return CheckRefusal.new(CheckRefusal.Reason.POST_CLOSED)

	# Stop if the workstation does not exist in the _check_by_workstation_id dictionary
	if not _check_by_workstation_id.has(p_workstation_id):
		return CheckRefusal.new(CheckRefusal.Reason.WORKSTATION_UNKNOWN)

	# Create a new active check for the player
	_active_check_by_player_id[p_player_id] = _ActiveCheck.new(p_workstation_id, post)
	return null


func complete_activity_check(p_player_id: StringName, p_now: float) -> WorkstationResult:

	# Stop if the player does not have an active check for this workstation
	var active: _ActiveCheck = _active_check_by_player_id.get(p_player_id, null)
	if active == null:
		return null

	# Remove the active check for the player
	end_activity_check(p_player_id)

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


func end_activity_check(p_player_id: StringName) -> void:
	_active_check_by_player_id.erase(p_player_id)


func close_post(p_post_id: StringName) -> void:
	var post: PostResource = _post_by_id.get(p_post_id, null)
	if post == null or post.is_closed:
		return
	post.is_closed = true
	post_closed.emit(p_post_id, get_player_ids_checking(p_post_id))


func get_post_id_checked_by(p_player_id: StringName) -> StringName:
	var active: _ActiveCheck = _active_check_by_player_id.get(p_player_id, null)
	return active.post.id if active != null else &""


func get_post_label(p_post_id: StringName) -> String:
	var post: PostResource = get_post(p_post_id)
	return '%s: "%s"' % [post.source, post.text] if post != null else ""

func get_post(p_post_id: StringName) -> PostResource:
	return _post_by_id.get(p_post_id, null)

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
