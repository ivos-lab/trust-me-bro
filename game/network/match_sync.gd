class_name MatchSync
extends Node

# Carries the match clock and the match end between the host and the other phones.
# Mounted at /root/NetworkManager/MatchSync on every phone from boot, so RPC paths always line up.
# The host owns the timer; other phones keep a local copy, count it down, and only ask.
# The timer object is changed in place and never replaced during a match: Main and Match hold it.

signal match_ended(reason: StringName)

var _transport: NetworkTransport = null
var _timer: MatchTimerState = null
var _is_host: bool = false
var _has_ended: bool = false
var _sync_left_sec: float = 0.0
var _reveal_left_sec: float = 0.0
var _reveal_done_ids: Array[String] = []


func setup(p_transport: NetworkTransport) -> void:
	_transport = p_transport


## Every phone. Called when the match starts, before Main reads the timer.
func start_match() -> void:
	_timer = MatchTimerRules.create_timer()
	_is_host = _transport != null and _transport.is_host()
	_has_ended = false
	_sync_left_sec = MatchTimerRules.MATCH_TIMER_SYNC_SEC
	_reveal_left_sec = MatchRules.REVEAL_TIMEOUT_SEC
	_reveal_done_ids.clear()


func clear() -> void:
	_timer = null
	_is_host = false
	_has_ended = false
	_reveal_done_ids.clear()


func get_timer() -> MatchTimerState:
	return _timer


## Every phone. Tells the host this player finished the role reveal.
func report_reveal_done() -> void:
	if _timer != null:
		request_reveal_done.rpc_id(1)


## Every phone, debug builds only. Asks the host to start or stop a stand-in meeting.
# shortcut: debug meeting toggle; remove with IV-111 [S-41] Call a meeting.
func toggle_debug_meeting() -> void:
	if OS.is_debug_build() and _timer != null:
		request_debug_meeting_toggle.rpc_id(1)


## Host only. A meeting calls this with MatchTimerRules.PauseReason.MEETING.
func pause_timer(reason: MatchTimerRules.PauseReason) -> void:
	if _is_host and _timer != null and not _has_ended and MatchTimerRules.pause(_timer, reason):
		_notify_timer_changed()


## Host only.
func resume_timer(reason: MatchTimerRules.PauseReason) -> void:
	if _is_host and _timer != null and not _has_ended and MatchTimerRules.resume(_timer, reason):
		_notify_timer_changed()


## Host only. Call when the player list changes: a player who left cannot hold up the reveal.
func resume_reveal_if_done() -> void:
	if not _is_host or _timer == null or _has_ended:
		return
	if not _timer.pause_reasons.has(MatchTimerRules.PauseReason.REVEAL):
		return
	if MatchRules.is_reveal_done(_transport.get_connected_player_ids(), _reveal_done_ids):
		resume_timer(MatchTimerRules.PauseReason.REVEAL)


## Host only. Ends the match at most once.
func end_match(reason: StringName) -> void:
	if not _is_host or _has_ended:
		return
	_has_ended = true
	for peer_id: int in _transport.get_admitted_peer_ids():
		notify_match_ended.rpc_id(peer_id, reason)
	match_ended.emit(reason)


func _process(delta: float) -> void:
	if _timer == null or _has_ended:
		return
	if not _is_host:
		MatchTimerRules.tick(_timer, minf(delta, MatchTimerRules.CLIENT_MAX_TICK_SEC))
		return

	if _timer.pause_reasons.has(MatchTimerRules.PauseReason.REVEAL):
		_reveal_left_sec -= delta
		if _reveal_left_sec <= 0.0:
			resume_timer(MatchTimerRules.PauseReason.REVEAL)

	MatchTimerRules.tick(_timer, delta)
	if MatchTimerRules.is_expired(_timer):
		end_match(MatchRules.END_REASON_TIME_UP)
		return

	_sync_left_sec -= delta
	if _sync_left_sec <= 0.0:
		_sync_left_sec = MatchTimerRules.MATCH_TIMER_SYNC_SEC
		var snapshot: Dictionary = _timer.to_dict()
		for peer_id: int in _transport.get_admitted_peer_ids():
			sync_match_timer.rpc_id(peer_id, snapshot)


func _notify_timer_changed() -> void:
	var snapshot: Dictionary = _timer.to_dict()
	for peer_id: int in _transport.get_admitted_peer_ids():
		notify_match_timer_changed.rpc_id(peer_id, snapshot)


# Returns the admitted player behind the caller, or "" for a peer the host never admitted.
func _get_sender_player_id() -> String:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	return _transport.get_player_id(sender)


# --- Phone to host ---

@rpc("any_peer", "call_local", "reliable")
func request_reveal_done() -> void:
	if not _is_host or _timer == null or _has_ended:
		return
	var player_id: String = _get_sender_player_id()
	if player_id.is_empty():
		return
	if not _reveal_done_ids.has(player_id):
		_reveal_done_ids.append(player_id)
	resume_reveal_if_done()


@rpc("any_peer", "call_local", "reliable")
func request_debug_meeting_toggle() -> void:
	if not OS.is_debug_build() or not _is_host or _timer == null or _has_ended:
		return
	if _get_sender_player_id().is_empty():
		return
	if _timer.pause_reasons.has(MatchTimerRules.PauseReason.MEETING):
		resume_timer(MatchTimerRules.PauseReason.MEETING)
	else:
		pause_timer(MatchTimerRules.PauseReason.MEETING)


# --- Host to phones ---

@rpc("authority", "call_remote", "reliable")
func notify_match_timer_changed(timer_dict: Dictionary) -> void:
	if not _is_host and _timer != null and not _has_ended:
		MatchTimerRules.apply_snapshot(_timer, timer_dict)


@rpc("authority", "call_remote", "unreliable_ordered")
func sync_match_timer(timer_dict: Dictionary) -> void:
	if not _is_host and _timer != null and not _has_ended:
		MatchTimerRules.apply_snapshot(_timer, timer_dict)


@rpc("authority", "call_remote", "reliable")
func notify_match_ended(reason: StringName) -> void:
	if _is_host or _timer == null or _has_ended:
		return
	_has_ended = true
	if reason == MatchRules.END_REASON_TIME_UP:
		MatchTimerRules.expire(_timer)
	match_ended.emit(reason)
