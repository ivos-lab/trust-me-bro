extends Node

## Runs one sample workstation end to end on one device, playing the host's part
## and feeding per-class logs into WorkstationDebugPanel.

const PLAYER_ID := &"ben"
const SITUATION_PATH := "res://data/situations/resources/lunaria_outbreak.tres"

var _state: WorkstationState
var _posts: Array[PostResource] = []
var _post_index := 0
var _match_started_msec := 0

@onready var _workstation: Workstation = $SampleWorkstation
@onready var _debug_panel: WorkstationDebugPanel = $DebugPanel


func _ready() -> void:
	_match_started_msec = Time.get_ticks_msec()
	_posts = _load_sample_posts()
	_state = WorkstationState.new([SampleCheck.new(_workstation.workstation_id)])

	_workstation.check_requested.connect(_on_check_requested)
	_workstation.activity_finished.connect(_on_activity_finished)
	_workstation.check_cancelled.connect(_on_check_cancelled)
	_state.post_closed.connect(_on_post_closed)

	_debug_panel.next_post_pressed.connect(_on_next_post_pressed)
	_debug_panel.close_post_pressed.connect(_on_close_post_pressed)

	_refresh_debug_info()
	_log_current_post()


func _on_check_requested(p_workstation_id: StringName) -> void:
	var post := _current_post()
	_debug_panel.append_log(
		"Workstation", 'signal check_requested(&"%s")' % p_workstation_id
	)
	var started := _state.start_check(PLAYER_ID, p_workstation_id, post)
	var checkers := _state.get_player_ids_checking(post.id)
	_debug_panel.append_log(
		"WorkstationState",
		'start_check(%s, &"%s", %s) -> %s (checking=%s)'
		% [PLAYER_ID, p_workstation_id, post.id, started, checkers]
	)
	_refresh_debug_info()
	if not started:
		return
	var post_label := '%s: "%s"' % [post.source, post.text]
	_workstation.open_activity(post_label)
	_debug_panel.append_log("Workstation", 'open_activity("%s")' % post.id)


func _on_activity_finished(p_workstation_id: StringName) -> void:
	_debug_panel.append_log(
		"Workstation", 'signal activity_finished(&"%s")' % p_workstation_id
	)
	var now := _get_match_time()
	var result := _state.finish_check(PLAYER_ID, now)
	_refresh_debug_info()
	if result == null:
		_debug_panel.append_log(
			"WorkstationState", "finish_check(%s, %.2f) -> null" % [PLAYER_ID, now]
		)
		_workstation.close_activity()
		return
	var color_name: String = WorkstationResult.ResultType.keys()[result.color]
	_debug_panel.append_log(
		"WorkstationResult",
		'color=%s, source="%s", post_closed=%s'
		% [color_name, result.source_label, result.post_closed]
	)
	_workstation.show_result(result)


func _on_check_cancelled(p_workstation_id: StringName) -> void:
	_debug_panel.append_log(
		"Workstation", 'signal check_cancelled(&"%s")' % p_workstation_id
	)
	_state.end_check(PLAYER_ID)
	_debug_panel.append_log("WorkstationState", "end_check(%s)" % PLAYER_ID)
	_workstation.close_activity()
	_refresh_debug_info()


func _on_post_closed(p_post_id: StringName, p_player_ids: Array[StringName]) -> void:
	_debug_panel.append_log(
		"WorkstationState",
		"signal post_closed(post_id=%s, player_ids=%s)" % [p_post_id, p_player_ids]
	)


func _on_next_post_pressed() -> void:
	_post_index = (_post_index + 1) % _posts.size()
	_refresh_debug_info()
	_log_current_post()


func _on_close_post_pressed() -> void:
	var post := _current_post()
	_debug_panel.append_log("WorkstationState", "close_post(%s)" % post.id)
	_state.close_post(post)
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


## Seconds since this demo match started.
func _get_match_time() -> float:
	return (Time.get_ticks_msec() - _match_started_msec) / 1000.0
