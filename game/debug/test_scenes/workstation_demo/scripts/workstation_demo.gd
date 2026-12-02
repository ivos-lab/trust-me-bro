extends Node

## Runs the sample workstations end to end on one device through WorkstationSync.
##
## With no network peer, this device is the host (peer 1), so every RPC runs locally.
## The demo sets up the match, logs each workstation signal, and feeds WorkstationDebugPanel.

const PLAYER_ID := &"ben"
const SITUATION_PATH := "res://data/situations/resources/lunaria_outbreak.tres"

var _state: WorkstationState
var _sync: WorkstationSync
var _posts: Array[PostResource] = []
var _post_index := 0
var _match_started_msec := 0

@onready var _sample_workstation: SampleWorkstation = $SampleWorkstation
@onready var _drag_workstation: SampleDragWorkstation = $SampleDragWorkstation
@onready var _debug_panel: WorkstationDebugPanel = $DebugPanel


func _ready() -> void:
	_match_started_msec = Time.get_ticks_msec()
	_posts = _load_sample_posts()

	var workstations: Array[Workstation] = [_sample_workstation, _drag_workstation]
	var checks: Array[WorkstationCheck] = []
	for workstation: Workstation in workstations:
		checks.append(SampleCheck.new(workstation.workstation_id))
	_state = WorkstationState.new(checks, _posts)
	_state.post_closed.connect(_on_post_closed)

	_sync = WorkstationSync.new()
	_sync.name = "WorkstationSync"
	add_child(_sync)
	_sync.setup_host(_state, _get_match_time, _find_player_id)
	# The sync connects first, so these logs run after the host has answered.
	for workstation: Workstation in workstations:
		_sync.register_workstation(workstation)
		workstation.check_requested.connect(_on_check_requested)
		workstation.activity_finished.connect(_on_activity_finished)
		workstation.check_cancelled.connect(_on_check_cancelled)
	_select_current_post()

	_debug_panel.next_post_pressed.connect(_on_next_post_pressed)
	_debug_panel.close_post_pressed.connect(_on_close_post_pressed)

	_refresh_debug_info()
	_log_current_post()


func _on_check_requested(p_workstation_id: StringName, p_post_id: StringName) -> void:
	_debug_panel.append_log(
		"Workstation", 'signal check_requested(&"%s", &"%s")' % [p_workstation_id, p_post_id]
	)
	_log_sync("request_check")


func _on_activity_finished(p_workstation_id: StringName) -> void:
	_debug_panel.append_log(
		"Workstation", 'signal activity_finished(&"%s")' % p_workstation_id
	)
	_log_sync("request_complete")


func _on_check_cancelled(p_workstation_id: StringName) -> void:
	_debug_panel.append_log(
		"Workstation", 'signal check_cancelled(&"%s")' % p_workstation_id
	)
	_log_sync("request_cancel")


func _on_post_closed(p_post_id: StringName, p_player_ids: Array[StringName]) -> void:
	_debug_panel.append_log(
		"WorkstationState",
		"signal post_closed(post_id=%s, player_ids=%s)" % [p_post_id, p_player_ids]
	)


func _on_next_post_pressed() -> void:
	_post_index = (_post_index + 1) % _posts.size()
	_select_current_post()
	_refresh_debug_info()
	_log_current_post()


func _on_close_post_pressed() -> void:
	var post := _current_post()
	_debug_panel.append_log("WorkstationState", "close_post(%s)" % post.id)
	_state.close_post(post.id)
	_refresh_debug_info()


func _load_sample_posts() -> Array[PostResource]:
	var situation := (load(SITUATION_PATH) as SituationResource).duplicate(true) as SituationResource
	var picked: Array[PostResource] = []
	var wanted_factualities: Array[PostResource.Factuality] = [
		PostResource.Factuality.TRUE,
		PostResource.Factuality.FALSE,
		PostResource.Factuality.LACKS_EVIDENCE,
	]
	for factuality: PostResource.Factuality in wanted_factualities:
		for candidate: PostResource in situation.posts:
			if candidate.factuality == factuality:
				candidate.id = StringName("post_%d" % (picked.size() + 1))
				picked.append(candidate)
				break
	return picked


func _refresh_debug_info() -> void:
	var post := _current_post()
	var segment_name: String = SituationSegmentResource.Segment.keys()[post.segment]
	var factuality_name: String = PostResource.Factuality.keys()[post.factuality]
	var status := "CLOSED" if post.is_closed else "OPEN"
	var post_text := (
		"Post: %s (%s)\nSource: %s · Segment: %s\nText: \"%s\"\nHost factuality: %s"
		% [post.id, status, post.source, segment_name, post.text, factuality_name]
	)

	var active_post := _state.get_post_id_checked_by(PLAYER_ID)
	var active_station := _state.get_workstation_id_used_by(PLAYER_ID)
	var active_text := "none" if active_post == &"" else "%s @ %s" % [active_post, active_station]
	var state_text := "Player: %s · Active check: %s" % [PLAYER_ID, active_text]
	_debug_panel.update_info(post_text, state_text)


func _log_current_post() -> void:
	var post := _current_post()
	var factuality_name: String = PostResource.Factuality.keys()[post.factuality]
	_debug_panel.append_log(
		"PostResource",
		'selected %s · source="%s" · factuality=%s (host)'
		% [post.id, post.source, factuality_name]
	)


func _current_post() -> PostResource:
	return _posts[_post_index]


## Logs the host's state after WorkstationSync handled a request.
func _log_sync(p_rpc_name: String) -> void:
	var active_post := _state.get_post_id_checked_by(PLAYER_ID)
	var active_text := "none" if active_post == &"" else "%s @ %s" % [
		active_post, _state.get_workstation_id_used_by(PLAYER_ID)
	]
	_debug_panel.append_log("WorkstationSync", "%s -> active check: %s" % [p_rpc_name, active_text])
	_refresh_debug_info()


## Stands in for NetworkManager: on this single device, every request comes from PLAYER_ID.
func _find_player_id(_p_peer_id: int) -> StringName:
	return PLAYER_ID


## Seconds since this demo match started.
func _get_match_time() -> float:
	return (Time.get_ticks_msec() - _match_started_msec) / 1000.0


## Stands in for the feed: every workstation's Check button asks for the selected post.
func _select_current_post() -> void:
	var post_id := _current_post().id
	_sample_workstation.selected_post_id = post_id
	_drag_workstation.selected_post_id = post_id
