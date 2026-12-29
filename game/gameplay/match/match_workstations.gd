class_name MatchWorkstations
extends Node

## Connects the workstations on the map to the running match.
##
## WorkstationSync runs the checks and knows nothing about the lobby, the feed or the situation.
## This script passes those in, so a workstation only has to be on the map to work in a match.

## Host only. A verdict that moves the blue/red bar.
signal verdict_counted(verdict: VerdictState.Verdict, is_correct: bool, workstations_checked: int)
## Every phone. Emitted when a post is closed for this phone's player after a verdict.
signal post_closed(post_id: StringName)
## Every phone. Emitted when the player picks a post from a workstation's post list.
signal post_picked_from_list(post_id: StringName)

const REGISTER_ERROR := (
	"Workstation '%s' was not registered. It needs a resource with a workstation_id, and a "
	+ "physical_id that no other workstation has."
)

var _feed_sync: FeedSync
var _workstations: Array[Workstation] = []
# Posts this phone's player already gave a verdict on. The host refuses them anyway.
var _closed_post_ids: Array[StringName] = []
var _carried_post_id: StringName = &""

# Host only variables
var _state: WorkstationState  # Null on every phone except the host.
var _posts: Array[PostResource] = []
var _genuine_records: Array[WorkstationRecordResource] = []
var _fake_records: Array[WorkstationRecordResource] = []

@onready var _sync: WorkstationSync = %WorkstationSync


## Every phone. Call once, before the host starts the feed.
func setup(feed_sync: FeedSync) -> void:
	_feed_sync = feed_sync
	_feed_sync.post_landed.connect(_on_post_landed)
	_feed_sync.feed_reset.connect(_refresh_post_options)
	_sync.post_closed.connect(_on_post_closed)
	_sync.verdict_accepted.connect(_on_verdict_accepted)
	# TEMP: wrong verdicts don't count at the bell; connect verdict_accepted to
	# MatchSync.record_fooled_players() for counted wrong verdicts once IV-111 merges.


## Every phone. Call once for each level or scene that has workstations, before the host starts.
func add_workstations_from(root: Node) -> void:
	for node: Node in root.find_children("*", "Workstation", true, false):
		var workstation: Workstation = node
		_workstations.append(workstation)
		_sync.register_workstation(workstation)
		_sync.power_changed.connect(workstation.show_power)
		workstation.post_picked_from_list.connect(post_picked_from_list.emit)
		workstation.set_carried_post_id(_carried_post_id)
	_refresh_post_options()


## Every phone. Passes the carried post to every registered workstation.
func set_carried_post_id(post_id: StringName) -> void:
	_carried_post_id = post_id
	for workstation: Workstation in _workstations:
		workstation.set_carried_post_id(post_id)


## Every phone. Returns the posts this player already gave a verdict on.
func get_closed_post_ids() -> Array[StringName]:
	return _closed_post_ids.duplicate()


## Every phone. Returns true if this player already gave a verdict on the post.
func is_post_closed(post_id: StringName) -> bool:
	return post_id in _closed_post_ids


## Host only. Runs the checks for this match. Players see a fake record only while it is planted.
func start_host(
	posts: Array[PostResource],
	genuine_records: Array[WorkstationRecordResource],
	fake_records: Array[WorkstationRecordResource]
) -> void:
	_posts = posts
	_genuine_records = genuine_records
	_fake_records = fake_records
	_state = WorkstationState.new()
	for workstation: Workstation in _workstations:
		if not _state.register_workstation(workstation.physical_id, workstation.resource):
			push_error(REGISTER_ERROR % workstation.physical_id)
	for post: FeedPost in _feed_sync.get_posts_newest_first():
		_register_landed_post(post.id)
	# TEMP: nobody can be voted out and the map has no power boxes; pass both in once they exist.
	_sync.setup_host(_state, NetworkManager.get_player_role, Callable(), [], _find_genuine_records)


## New host only. Goes on from the old host's backup.
func take_over_host(
	posts: Array[PostResource],
	genuine_records: Array[WorkstationRecordResource],
	fake_records: Array[WorkstationRecordResource],
	is_meeting_active: bool,
	backup: Dictionary
) -> void:
	start_host(posts, genuine_records, fake_records)
	_state.restore_backup(backup, _find_record)
	_sync.continue_after_handover()
	_sync.set_meeting_active(is_meeting_active)


## Host only. Returns what the next host needs to go on with every player's checks.
func create_backup() -> Dictionary:
	return _state.to_backup() if _state != null else {}


## A phone that rejoined. Another phone runs the match now, so this one forgets its host data.
func rejoin_as_client() -> void:
	_state = null
	_posts = []
	_genuine_records = []
	_fake_records = []
	_sync.stop_hosting()
	_sync.request_power_state.rpc_id(1)


## Host only. A meeting stops every check.
func set_meeting_active(is_active: bool) -> void:
	_sync.set_meeting_active(is_active)


## Host only. Call when players drop, leave or come back.
func update_roster(lobby: LobbyState) -> void:
	_sync.release_missing_players(lobby)


func _on_post_landed(post: FeedPost) -> void:
	_register_landed_post(post.id)
	_refresh_post_options()


func _on_post_closed(post_id: StringName) -> void:
	if post_id not in _closed_post_ids:
		_closed_post_ids.append(post_id)
	_refresh_post_options()
	post_closed.emit(post_id)


func _on_verdict_accepted(
	player_id: StringName,
	_workstation_id: StringName,
	post: PostResource,
	verdict: VerdictState.Verdict,
	is_correct: bool,
	is_counted: bool
) -> void:
	if not is_counted:
		return
	var workstations_checked := _state.get_record_state().count_checked_workstations(
		player_id, post.id
	)
	verdict_counted.emit(verdict, is_correct, workstations_checked)


func _refresh_post_options() -> void:
	var options := _feed_sync.build_post_options().filter(
		func(option: PostOption) -> bool: return option.post.id not in _closed_post_ids
	)
	for workstation: Workstation in _workstations:
		workstation.set_post_options(options)


## Host only. Players can check a post only after it lands, so a phone can't ask about one early.
func _register_landed_post(post_id: StringName) -> void:
	if _state == null:
		return
	for post: PostResource in _posts:
		if post.id == post_id:
			_state.register_post(post)
			return


## Fake records are left out: a player sees one only while the Peddler has it planted.
# TEMP: does what SituationResource.get_records() does; call that instead once IV-198 merges.
func _find_genuine_records(
	workstation_id: StringName, post: PostResource
) -> Array[WorkstationRecordResource]:
	return _genuine_records.filter(
		func(record: WorkstationRecordResource) -> bool:
			return record.workstation_id == workstation_id and record.is_about(post)
	)


## Finds fake records too, so the ones the Peddler planted survive a host handover.
func _find_record(record_id: StringName) -> WorkstationRecordResource:
	for record: WorkstationRecordResource in _genuine_records + _fake_records:
		if record.id == record_id:
			return record
	return null
