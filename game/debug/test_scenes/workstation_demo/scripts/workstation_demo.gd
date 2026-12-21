extends Node

## Runs the sample workstations end to end on one device through WorkstationSync.
##
## With no network peer, this device is the host (peer 1), so every RPC runs locally.
## The demo sets up the match, logs each workstation signal, and feeds WorkstationDebugPanel.

const PLAYER_ID := &"ben"
const SITUATION_PATH := "res://data/situations/resources/lunaria_outbreak.tres"
const SAVED_POST_COUNT := 2

var _state: WorkstationState
var _sync: WorkstationSync
var _posts: Array[PostResource] = []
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
	_give_post_options()

	_refresh_debug_info()
	_debug_panel.append_log(
		"PostOption", "%d posts on offer, first %d saved" % [_posts.size(), SAVED_POST_COUNT]
	)


func _on_check_requested(p_workstation_id: StringName, p_post_id: StringName) -> void:
	_debug_panel.append_log(
		"Workstation", 'signal check_requested(&"%s", &"%s")' % [p_workstation_id, p_post_id]
	)
	_log_sync("request_check")


func _on_activity_finished(p_workstation_id: StringName) -> void:
	_debug_panel.append_log("Workstation", 'signal activity_finished(&"%s")' % p_workstation_id)
	_log_sync("request_complete")


func _on_check_cancelled(p_workstation_id: StringName) -> void:
	_debug_panel.append_log("Workstation", 'signal check_cancelled(&"%s")' % p_workstation_id)
	_log_sync("request_cancel")


func _load_sample_posts() -> Array[PostResource]:
	var situation := (
		(load(SITUATION_PATH) as SituationResource).duplicate(true) as SituationResource
	)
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
	var post_text := _describe_posts(true)

	var active_post := _state.get_post_id_checked_by(PLAYER_ID)
	var active_station := _state.get_workstation_id_used_by(PLAYER_ID)
	var active_text := "none" if active_post == &"" else "%s @ %s" % [active_post, active_station]
	var state_text := "Player: %s · Active check: %s" % [PLAYER_ID, active_text]
	_debug_panel.update_info(post_text, state_text)


## Logs the host's state after WorkstationSync handled a request.
func _log_sync(p_rpc_name: String) -> void:
	var active_post := _state.get_post_id_checked_by(PLAYER_ID)
	var active_text := (
		"none"
		if active_post == &""
		else "%s @ %s" % [active_post, _state.get_workstation_id_used_by(PLAYER_ID)]
	)
	_debug_panel.append_log("WorkstationSync", "%s -> active check: %s" % [p_rpc_name, active_text])
	_refresh_debug_info()


## Stands in for NetworkManager: on this single device, every request comes from PLAYER_ID.
func _find_player_id(_p_peer_id: int) -> StringName:
	return PLAYER_ID


## Seconds since this demo match started.
func _get_match_time() -> float:
	return (Time.get_ticks_msec() - _match_started_msec) / 1000.0


## Stands in for the feed and saved posts: every post is offered, and the first
## SAVED_POST_COUNT count as saved. Built from public fields only, never factuality.
func _give_post_options() -> void:
	var options: Array[PostOption] = []
	for index: int in _posts.size():
		var post := _posts[index]
		var label := '%s: "%s"' % [post.source, post.text]
		options.append(PostOption.new(post.id, label, index < SAVED_POST_COUNT))
	for workstation: Workstation in [_sample_workstation, _drag_workstation] as Array[Workstation]:
		workstation.set_post_options(options)


## One line per post for the debug panel. Factuality is shown only when p_show_factuality.
func _describe_posts(p_show_factuality: bool) -> String:
	var lines: Array[String] = ["Posts on offer (first %d saved):" % SAVED_POST_COUNT]
	for post: PostResource in _posts:
		var line := '  %s · %s: "%s"' % [post.id, post.source, post.text]
		if p_show_factuality:
			line += " · %s" % PostResource.Factuality.keys()[post.factuality]
		lines.append(line)
	return "\n".join(lines)
