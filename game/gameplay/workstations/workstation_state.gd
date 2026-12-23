class_name WorkstationState

## Tracks active workstation checks and computes results for one match.
##
## Host only, one per match, never sent to a phone. Each player has at most one active check;
## starting a new one replaces the old one. A result goes only to the player who ran the check,
## and no player's check limits another's: anyone can check any post at any time.

var _active_check_by_player_id: Dictionary[StringName, _ActiveCheck] = {}
var _check_by_workstation_id: Dictionary[StringName, WorkstationCheck] = {}
var _post_by_id: Dictionary[StringName, PostResource] = {}


func _init(checks: Array[WorkstationCheck] = [], posts: Array[PostResource] = []) -> void:
	for check: WorkstationCheck in checks:
		register_check(check)
	for post: PostResource in posts:
		register_post(post)


func register_check(check: WorkstationCheck) -> void:
	_check_by_workstation_id[check.workstation_id] = check


func register_post(post: PostResource) -> void:
	_post_by_id[post.id] = post


func start_activity_check(
	player_id: StringName, workstation_id: StringName, post_id: StringName
) -> CheckRefusal:
	var post: PostResource = get_post(post_id)
	if post == null:
		return CheckRefusal.new(CheckRefusal.Reason.POST_MISSING)

	if not _check_by_workstation_id.has(workstation_id):
		return CheckRefusal.new(CheckRefusal.Reason.WORKSTATION_UNKNOWN)

	_active_check_by_player_id[player_id] = _ActiveCheck.new(workstation_id, post)
	return null


func complete_activity_check(player_id: StringName, now: float) -> WorkstationResult:
	var active: _ActiveCheck = _active_check_by_player_id.get(player_id, null)
	if active == null:
		return null

	end_activity_check(player_id)

	var check: WorkstationCheck = _check_by_workstation_id.get(active.workstation_id, null)
	if check == null:
		return null

	var result: WorkstationResult = check._compute_result(active.post, now)
	if result == null:
		return null

	result.segment = active.post.segment
	return result


func end_activity_check(player_id: StringName) -> void:
	_active_check_by_player_id.erase(player_id)


func get_post_id_checked_by(player_id: StringName) -> StringName:
	var active: _ActiveCheck = _active_check_by_player_id.get(player_id, null)
	return active.post.id if active != null else &""


func get_post_label(post_id: StringName) -> String:
	var post: PostResource = get_post(post_id)
	return '%s: "%s"' % [post.source, post.text] if post != null else ""


func get_post(post_id: StringName) -> PostResource:
	return _post_by_id.get(post_id, null)


func get_workstation_id_used_by(player_id: StringName) -> StringName:
	var active: _ActiveCheck = _active_check_by_player_id.get(player_id, null)
	return active.workstation_id if active != null else &""


class _ActiveCheck:
	var workstation_id: StringName
	var post: PostResource

	func _init(p_workstation_id: StringName, p_post: PostResource) -> void:
		workstation_id = p_workstation_id
		post = p_post
