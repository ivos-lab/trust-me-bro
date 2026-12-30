class_name MatchSync
extends Node

## Carries the match clock between the host and the other phones.
## Mounted at /root/NetworkManager/MatchSync on every phone from boot, so RPC paths line up.
## The host's Timer is the clock. The host tells every phone the whole seconds left when the
## shown second changes and when a meeting pauses or resumes it; the other phones only show them.
## The transport owns the match end: at time-up the host only asks it to end the match.

# Every phone. The shown second changed, or a pause started or ended.
signal time_changed(seconds: int, paused: bool)
# Every phone. Someone used the megaphone. Says how many were fooled and where, never who.
signal meeting_called(caller_id: StringName, fooled_count: int, fooled_places: Array)

var _transport: NetworkTransport = null
var _timer: Timer = null
var _is_active := false
var _seconds_left := 0
var _is_paused := false
# Raised on every pause or resume, so a late unreliable update never undoes one.
var _revision := 0
# Host only: each station's player ids with a wrong verdict there since the last megaphone call.
# Never sent to a phone, because the announcement must not say who was fooled.
var _fooled_by_workstation: Dictionary[String, Array] = {}
# Runs while nobody may use the megaphone: at the start of a match, and after each meeting.
var _megaphone_timer: Timer = null


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_on_timer_timeout)
	add_child(_timer)
	_megaphone_timer = Timer.new()
	_megaphone_timer.one_shot = true
	add_child(_megaphone_timer)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.peer_connected.connect(_on_peer_connected)


# Host only. Timer has no tick signal, so this watches for the shown second to change.
func _process(_delta: float) -> void:
	if not _is_active or _timer.is_stopped():
		return
	if not _is_host():
		# A phone that stopped hosting (handover, step-down) no longer owns the clock.
		_timer.stop()
		return
	if _is_paused:
		return
	var seconds: int = ceili(_timer.time_left)
	if seconds == _seconds_left:
		return
	_seconds_left = seconds
	sync_time_left.rpc(seconds, false, _revision)
	time_changed.emit(seconds, false)


func setup(transport: NetworkTransport) -> void:
	_transport = transport


## Every phone. Called when the match starts, before Main reads the time.
func start_match() -> void:
	_fooled_by_workstation.clear()
	_megaphone_timer.start(CallMeetingRules.MEGAPHONE_WAIT_SEC)
	_is_active = true
	_is_paused = false
	_revision = 0
	_seconds_left = ceili(MatchTimerRules.MATCH_DURATION_SEC)
	_timer.paused = false
	if _is_host():
		_timer.start(MatchTimerRules.MATCH_DURATION_SEC)
	time_changed.emit(_seconds_left, false)


func clear() -> void:
	_is_active = false
	_timer.stop()
	_megaphone_timer.stop()


func get_seconds_left() -> int:
	return _seconds_left


func get_megaphone_seconds_left() -> int:
	return ceili(_megaphone_timer.time_left)


func is_timer_paused() -> bool:
	return _is_paused


## New host only. The old host's clock is gone, so this phone starts it again from the last
## time it was told, keeping a meeting pause.
func take_over_clock() -> void:
	if not _is_active:
		return
	if _seconds_left <= 0:
		_transport.end_match(LobbyRules.END_REASON_TIME_UP)
		return
	_timer.start(float(_seconds_left))
	_timer.paused = _is_paused


## Every phone, debug builds only. Asks the host to start or stop a stand-in meeting.
# TEMP: debug meeting toggle; replace with the call-a-meeting flow.
func toggle_debug_meeting() -> void:
	if OS.is_debug_build() and _is_active and multiplayer.has_multiplayer_peer():
		request_debug_meeting_toggle.rpc_id(1)


## Every phone. Asks the host to use the megaphone; the host decides.
func call_meeting() -> void:
	if not _is_active or not multiplayer.has_multiplayer_peer():
		return
	request_call_meeting.rpc_id(1)


## Host only. A meeting calls this.
func pause_timer() -> void:
	_set_paused(true)


## Host only.
func resume_timer() -> void:
	_set_paused(false)


## Host only. A wrong verdict calls this. Each player counts once per station.
func record_fooled_players(player_id: String, workstation_id: String) -> void:
	if not _is_active or not _is_host():
		return
	if not _fooled_by_workstation.has(workstation_id):
		_fooled_by_workstation[workstation_id] = []
	if not _fooled_by_workstation[workstation_id].has(player_id):
		_fooled_by_workstation[workstation_id].append(player_id)


# --- Phone to host ---

@rpc("any_peer", "call_local", "reliable")
func request_debug_meeting_toggle() -> void:
	if not OS.is_debug_build() or not _is_active or not _is_host():
		return
	if _get_sender_player_id().is_empty():
		return
	_set_paused(not _is_paused)


# Only ever pauses, so a second call never ends the meeting.
@rpc("any_peer", "call_local", "reliable")
func request_call_meeting() -> void:
	if not _is_host() or not _is_active:
		return
	var caller: PlayerInfo = _transport.get_player(_get_sender_player_id())
	var is_megaphone_ready: bool = _megaphone_timer.is_stopped()
	if not CallMeetingRules.can_call_meeting(caller, _is_paused, is_megaphone_ready):
		return
	pause_timer()
	# The match clock ran out just before the megaphone call, so there is no meeting to announce.
	if not _is_paused:
		return
	var fooled_count: int = _get_fooled_count()
	var fooled_places: Array[String] = _get_fooled_places(fooled_count)
	notify_meeting_called.rpc(caller.id, fooled_count, fooled_places)
	_fooled_by_workstation.clear()


# --- Host to phones ---

@rpc("authority", "call_local", "reliable")
func notify_meeting_called(caller_id: StringName, fooled_count: int, fooled_places: Array) -> void:
	if _is_active:
		meeting_called.emit(caller_id, fooled_count, fooled_places)


@rpc("authority", "call_remote", "reliable")
func notify_pause_changed(seconds: int, paused: bool, revision: int) -> void:
	_apply_time(seconds, paused, revision)


@rpc("authority", "call_remote", "unreliable_ordered")
func sync_time_left(seconds: int, paused: bool, revision: int) -> void:
	_apply_time(seconds, paused, revision)


# The most players fooled at any one workstation since the last megaphone call. 0 when nobody was.
func _get_fooled_count() -> int:
	if _fooled_by_workstation.is_empty():
		return 0
	var counts: Array = _fooled_by_workstation.values().map(
		func(players: Array) -> int: return players.size()
	)
	return counts.max()


# The workstations where that many players got fooled. More than one is a tie.
func _get_fooled_places(max_count: int) -> Array[String]:
	var fooled_places: Array[String] = []
	for workstation_id: String in _fooled_by_workstation.keys():
		if _fooled_by_workstation[workstation_id].size() == max_count:
			fooled_places.append(workstation_id.capitalize())
	return fooled_places


func _set_paused(paused: bool) -> void:
	if not _is_active or not _is_host() or paused == _is_paused:
		return
	if _timer.is_stopped():
		return
	_is_paused = paused
	if not paused:
		_megaphone_timer.start(CallMeetingRules.MEGAPHONE_WAIT_SEC)
	_timer.paused = paused
	_revision += 1
	notify_pause_changed.rpc(_seconds_left, paused, _revision)
	time_changed.emit(_seconds_left, paused)


# A packet older than the last pause or resume this phone heard is stale, so it changes nothing.
func _apply_time(seconds: int, paused: bool, revision: int) -> void:
	if not _is_active or revision < _revision:
		return
	var seconds_shown: int = clampi(seconds, 0, ceili(MatchTimerRules.MATCH_DURATION_SEC))
	var is_changed: bool = seconds_shown != _seconds_left or paused != _is_paused
	# The meeting just ended, so this phone starts the megaphone wait too.
	if _is_paused and not paused:
		_megaphone_timer.start(CallMeetingRules.MEGAPHONE_WAIT_SEC)
	_revision = revision
	_seconds_left = seconds_shown
	_is_paused = paused
	if is_changed:
		time_changed.emit(seconds_shown, paused)


func _on_timer_timeout() -> void:
	if _is_active and _is_host():
		_transport.end_match(LobbyRules.END_REASON_TIME_UP)


# A new host numbers its pauses from its own copy, so a phone that reconnects starts counting again.
func _on_connected_to_server() -> void:
	_revision = 0


# A phone that (re)connects mid-match has missed every pause, and nothing else is sent while the
# clock is paused, so the host hands it the current time and pause right away.
func _on_peer_connected(peer_id: int) -> void:
	if _is_active and _is_host():
		notify_pause_changed.rpc_id(peer_id, _seconds_left, _is_paused, _revision)


# Checked at call time, never cached: a phone has no peer between hosting and rejoining.
func _is_host() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.is_server()


# Returns the admitted player behind the caller, or &"" for a peer the host never admitted.
func _get_sender_player_id() -> StringName:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	return _transport.get_player_id(sender)
