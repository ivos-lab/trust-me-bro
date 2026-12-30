# gdlint: disable=max-public-methods
# RPCs must sit on one node with one path, and gdlint counts each of them as a public method.
class_name WorkstationSync
extends Node

## Carries workstation requests from phones to the host, and the host's replies back.
##
## The same script sits at the same path on every phone so RPCs line up. Phones only ask;
## the host works out who is asking from the sender's peer id, never from an argument, and
## replies only to the players it concerns. Reply RPCs run on a phone, so they use only their
## arguments and the phone's own variables, never _state.

## Host only. The verdict system listens to this signal to score the verdict.
signal verdict_accepted(
	player_id: StringName,
	workstation_id: StringName,
	post: PostResource,
	verdict: VerdictState.Verdict,
	is_correct: bool,
	is_counted: bool,
)

## Host only. Never tell a phone was_fake here; the tear system decides what a player learns.
signal record_torn(
	player_id: StringName, workstation_id: StringName, post: PostResource, was_fake: bool
)

## Any phone. Workstations and power boxes listen to this to show or hide the brownout.
signal power_changed(is_power_out: bool)

## The phone of the player who already gave a verdict on this post. Post lists listen to this to
## leave the post out.
signal post_closed(post_id: StringName)

# Any phone
var is_power_out := false
var _workstation_node_by_physical_id: Dictionary[StringName, Workstation] = {}
# Only the host's replies change this, so it always matches the check the host last sent.
var _open_workstation: Workstation
# True from a request until the host's reply, so a double tap never sends two. Close ignores it, so
# a player is never stuck.
var _is_waiting_for_reply := false

# Host only variables
var _state: WorkstationState  # Null on every phone except the host.
var _find_role: Callable  # Player id to role.
var _find_voted_out: Callable  # Player id to whether they are voted out.
var _find_records: Callable  # Workstation id and post to that post's genuine records.
var _find_player_id: Callable  # Peer id to player id; empty uses NetworkManager.
var _power_box_ids: Array[StringName] = []
var _is_meeting_active := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	# A dropped phone may have missed updates, so the player opens the workstation again.
	multiplayer.server_disconnected.connect(_close_open_workstation)


## Host only. Runs the brownout cooldown, which stops during meetings.
func _process(delta: float) -> void:
	if _state != null and not _is_meeting_active:
		_state.get_brownout_state().advance_cooldown(delta)


## Host only. Match setup calls this once, before the first check.
## Without find_role nobody can tear or use a power box. Without find_records every check without a
## fake record finds nothing. A real match leaves find_player_id empty; the debug scene passes its
## own.
func setup_host(
	state: WorkstationState,
	find_role := Callable(),
	find_voted_out := Callable(),
	power_box_ids: Array[StringName] = [],
	find_records := Callable(),
	find_player_id := Callable()
) -> void:
	_state = state
	_find_role = find_role
	_find_voted_out = find_voted_out
	_power_box_ids = power_box_ids.duplicate()
	_find_records = find_records
	_find_player_id = find_player_id
	_is_meeting_active = false


## New host only. Call after restoring the old host's state. The handover stopped this phone's own
## check too, and the backup may be a moment old, so every phone shows the power the host has.
func continue_after_handover() -> void:
	_close_open_workstation()
	_send_power_to_everyone()


## A phone that is no longer the host. Drops everything only the host may know.
func stop_hosting() -> void:
	_close_open_workstation()
	_state = null
	_find_role = Callable()
	_find_voted_out = Callable()
	_find_records = Callable()
	_find_player_id = Callable()
	_power_box_ids = []


## Every phone. Match setup calls this once for each workstation on the map.
func register_workstation(workstation: Workstation) -> void:
	_workstation_node_by_physical_id[workstation.physical_id] = workstation
	workstation.check_requested.connect(_on_check_requested)
	workstation.activity_finished.connect(_on_activity_finished)
	workstation.check_cancelled.connect(_on_check_cancelled)
	workstation.verdict_given.connect(_on_verdict_given)
	workstation.tear_requested.connect(_on_tear_requested)


func get_workstation_node(physical_id: StringName) -> Workstation:
	return _workstation_node_by_physical_id.get(physical_id, null)


## Host only. The meeting system calls this when a meeting starts and when it ends.
## A meeting drops unfinished minigames and closes every workstation. Its end restores torn records.
func set_meeting_active(is_active: bool) -> void:
	if _state == null or is_active == _is_meeting_active:
		return

	_is_meeting_active = is_active
	if not is_active:
		_state.get_record_state().restore_torn_records()
		return

	_state.cancel_all_minigames()
	for peer_id: int in _get_player_peer_ids():
		notify_check_interrupted.rpc_id(peer_id)


## Host only. Match setup calls this whenever the roster changes.
## A dropped player keeps a finished result; a player who is out for good keeps nothing.
func release_missing_players(lobby: LobbyState) -> void:
	if _state == null:
		return

	for player_id: StringName in _state.get_investigating_player_ids():
		var player: PlayerInfo = lobby.find_player(player_id)
		if player == null or player.connection_state == PlayerInfo.ConnectionState.OUT:
			_state.end_activity_check(player_id)
		elif player.connection_state == PlayerInfo.ConnectionState.RECONNECTING:
			_state.cancel_minigame(player_id)


# --- Player -> Host Functions ---
# The host refuses every action during a meeting, so whichever it handles first wins. It answers
# every request a normal game can send, so a phone never waits for nothing.

## Request a check from the host based off the current state of the player's checks
@rpc("any_peer", "call_local", "reliable")
func request_check(physical_id: StringName, post_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_acting_player_id(sender)
	if player_id == &"":
		return
	var check_refusal := WorkstationRules.start_activity_check(
		_state, player_id, physical_id, post_id, _get_genuine_records(physical_id, post_id)
	)

	if check_refusal != null:
		reject_check.rpc_id(sender, physical_id, post_id, check_refusal.reason)
		return

	var investigation := _state.get_investigation(player_id)
	if investigation == null:
		return

	if investigation.current_phase == WorkstationInvestigation.Phase.MINIGAME:
		accept_check.rpc_id(sender, physical_id, _state.get_post_label(post_id))
	else:
		show_investigation.rpc_id(sender, physical_id, investigation.to_public_dict())


## Runs when a workstation node verifies that a minigame has been completed.
@rpc("any_peer", "call_local", "reliable")
func request_complete_minigame(physical_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_acting_player_id(sender)
	if player_id == &"":
		return

	if not _is_checking_at(player_id, physical_id):
		notify_activity_closed.rpc_id(sender, physical_id)
		return

	# A minigame that already finished stays as it is, and the phone shows its result again.
	var investigation: WorkstationInvestigation = _state.get_investigation(player_id)
	var genuine_records := _get_genuine_records(physical_id, investigation.post.id)
	WorkstationRules.finish_minigame(_state, player_id, genuine_records, _rng)
	show_investigation.rpc_id(sender, physical_id, investigation.to_public_dict())


@rpc("any_peer", "call_local", "reliable")
func request_cancel(physical_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_acting_player_id(sender)
	if player_id == &"":
		return

	# Closing drops an unfinished minigame. A finished result stays for when they come back.
	if _is_checking_at(player_id, physical_id):
		_state.cancel_minigame(player_id)
	notify_activity_closed.rpc_id(sender, physical_id)


@rpc("any_peer", "call_local", "reliable")
func request_verdict(physical_id: StringName, verdict: VerdictState.Verdict) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_acting_player_id(sender)
	if player_id == &"":
		return

	# Only a changed game sends an unknown verdict, so it gets no reply.
	if not verdict in VerdictState.Verdict.values():
		return

	if not _is_checking_at(player_id, physical_id):
		notify_activity_closed.rpc_id(sender, physical_id)
		return

	var investigation := _state.get_investigation(player_id)

	var refusal := WorkstationRules.accept_verdict(_state, player_id)
	if refusal != null:
		reject_verdict.rpc_id(sender, physical_id, refusal.reason)
		return

	var is_correct := VerdictRules.is_correct(investigation.post.factuality, verdict)
	var is_voted_out := _is_voted_out(player_id)
	var is_counted := VerdictRules.is_counted(_get_role(player_id), is_voted_out)

	accept_verdict.rpc_id(
		sender, physical_id, investigation.post.id, verdict, is_correct, is_voted_out
	)
	(
		verdict_accepted
		. emit(
			player_id,
			investigation.workstation_id,
			investigation.post,
			verdict,
			is_correct,
			is_counted,
		)
	)


## Tears the record the player is viewing, and updates every player whose record this removed.
@rpc("any_peer", "call_local", "reliable")
func request_tear(physical_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_acting_player_id(sender)
	if player_id == &"":
		return

	if not _is_checking_at(player_id, physical_id):
		notify_activity_closed.rpc_id(sender, physical_id)
		return

	var investigation := _state.get_investigation(player_id)
	var was_fake := _state.is_viewing_fake(player_id)
	var viewer_ids := _get_record_viewer_ids()
	var refusal := WorkstationRules.tear_record(
		_state, player_id, _get_role(player_id), _is_voted_out(player_id)
	)
	if refusal != null:
		reject_tear.rpc_id(sender, physical_id, refusal.reason)
		return

	accept_tear.rpc_id(sender, investigation.to_public_dict())
	for viewer_id: StringName in viewer_ids:
		if viewer_id == player_id:
			continue
		var viewed := _state.get_investigation(viewer_id)
		var peer_id := _get_peer_id(viewer_id)
		if viewed.current_phase == WorkstationInvestigation.Phase.RECORD_TORN and peer_id != 0:
			update_investigation.rpc_id(peer_id, viewed.to_public_dict())

	record_torn.emit(player_id, investigation.workstation_id, investigation.post, was_fake)


## A power box calls this with rpc_id(1) when the player flips it down.
@rpc("any_peer", "call_local", "reliable")
func request_brownout(box_id: StringName) -> void:
	var player_id := _get_player_id(_get_sender_on_host())
	if player_id == &"" or _is_meeting_active or box_id not in _power_box_ids:
		return

	if not WorkstationRules.can_start_brownout(_get_role(player_id), _is_voted_out(player_id)):
		return

	if not _state.get_brownout_state().start(box_id):
		return

	for cancelled_id: StringName in WorkstationRules.cancel_unpowered_minigames(_state):
		var peer_id := _get_peer_id(cancelled_id)
		if peer_id != 0:
			notify_check_interrupted.rpc_id(peer_id)
	_send_power_to_everyone()


## A power box calls this with rpc_id(1) when the player flips it back up.
@rpc("any_peer", "call_local", "reliable")
func request_restore_power(box_id: StringName) -> void:
	var player_id := _get_player_id(_get_sender_on_host())
	if player_id == &"" or _is_meeting_active:
		return

	if not WorkstationRules.can_restore_power(_get_role(player_id), _is_voted_out(player_id)):
		return

	if _state.get_brownout_state().restore(box_id):
		_send_power_to_everyone()


## A phone calls this with rpc_id(1) once its match is ready, and again after it rejoins.
@rpc("any_peer", "call_local", "reliable")
func request_power_state() -> void:
	var sender := _get_sender_on_host()
	if _get_player_id(sender) != &"":
		sync_power.rpc_id(sender, _state.get_brownout_state().is_active())


# --- Phone: replies from the host ---

@rpc("authority", "call_local", "reliable")
func accept_check(physical_id: StringName, post_label: String) -> void:
	_is_waiting_for_reply = false
	var workstation := get_workstation_node(physical_id)
	if workstation == null:
		return
	_set_open_workstation(workstation)
	workstation.open_activity(post_label)
	workstation.uncover_screen()


## Show the investigation to the player through the workstation.
@rpc("authority", "call_local", "reliable")
func show_investigation(physical_id: StringName, investigation_dict: Dictionary) -> void:
	_is_waiting_for_reply = false
	var workstation := get_workstation_node(physical_id)
	if workstation == null:
		return
	_set_open_workstation(workstation)
	workstation.show_investigation(investigation_dict)
	workstation.uncover_screen()


## Another player's action changed the check on this phone's screen, such as a tear.
## A closed workstation stays closed; the player sees the change when they open it again.
## This answers no request, so a phone waiting for a reply keeps waiting.
@rpc("authority", "call_local", "reliable")
func update_investigation(investigation_dict: Dictionary) -> void:
	if _open_workstation != null:
		_open_workstation.show_investigation(investigation_dict)


## The host tore the record this player asked to tear.
@rpc("authority", "call_local", "reliable")
func accept_tear(investigation_dict: Dictionary) -> void:
	_is_waiting_for_reply = false
	update_investigation(investigation_dict)


## The host saved the verdict. Only this player learns whether it was correct. Never send
## is_counted here, because the Peddler's screen must look the same as a Citizen's.
## A workstation the player closed in the meantime stays closed, but the post still leaves the list.
@rpc("authority", "call_local", "reliable")
func accept_verdict(
	physical_id: StringName,
	post_id: StringName,
	verdict: VerdictState.Verdict,
	is_correct: bool,
	is_voted_out: bool,
) -> void:
	_is_waiting_for_reply = false
	var workstation := get_workstation_node(physical_id)
	if workstation != null and workstation == _open_workstation:
		workstation.show_verdict_result(verdict, is_correct, is_voted_out)
	post_closed.emit(post_id)


@rpc("authority", "call_local", "reliable")
func reject_check(
	physical_id: StringName, post_id: StringName, reason: CheckRefusal.Reason
) -> void:
	_show_refusal(physical_id, CheckRefusal.new(reason))
	# This phone forgot the verdict, for example because the game was restarted.
	if reason == CheckRefusal.Reason.POST_CLOSED:
		post_closed.emit(post_id)


@rpc("authority", "call_local", "reliable")
func reject_verdict(physical_id: StringName, reason: VerdictRefusal.Reason) -> void:
	_show_refusal(physical_id, VerdictRefusal.new(reason))


@rpc("authority", "call_local", "reliable")
func reject_tear(physical_id: StringName, reason: TearRefusal.Reason) -> void:
	_show_refusal(physical_id, TearRefusal.new(reason))


@rpc("authority", "call_local", "reliable")
func notify_activity_closed(physical_id: StringName) -> void:
	_is_waiting_for_reply = false
	var workstation := get_workstation_node(physical_id)
	if workstation == null:
		return
	if workstation == _open_workstation:
		_open_workstation = null
	workstation.close_activity()
	workstation.uncover_screen()


## A meeting or a brownout stopped the check on this phone's screen.
@rpc("authority", "call_local", "reliable")
func notify_check_interrupted() -> void:
	_close_open_workstation()


## Says only whether the power is out, never which power box caused it.
@rpc("authority", "call_local", "reliable")
func sync_power(is_out: bool) -> void:
	if is_out == is_power_out:
		return
	is_power_out = is_out
	power_changed.emit(is_power_out)


# --- Phone: send the player's actions to the host (peer 1) ---


func _on_check_requested(physical_id: StringName, post_id: StringName) -> void:
	if _start_request():
		request_check.rpc_id(1, physical_id, post_id)
		return
	# No request was sent, so no reply will come.
	var workstation := get_workstation_node(physical_id)
	if workstation != null:
		workstation.uncover_screen()


func _on_activity_finished(physical_id: StringName) -> void:
	if _start_request():
		request_complete_minigame.rpc_id(1, physical_id)


func _on_check_cancelled(physical_id: StringName) -> void:
	if _is_connected():
		request_cancel.rpc_id(1, physical_id)


func _on_verdict_given(physical_id: StringName, verdict: VerdictState.Verdict) -> void:
	if _start_request():
		request_verdict.rpc_id(1, physical_id, verdict)


func _on_tear_requested(physical_id: StringName) -> void:
	if _start_request():
		request_tear.rpc_id(1, physical_id)


# --- Phone: helpers ---


## Returns whether this phone may send a request now, and holds back the next one until the reply.
func _start_request() -> bool:
	if _is_waiting_for_reply or not _is_connected():
		return false
	_is_waiting_for_reply = true
	return true


## Returns false while this phone is rejoining, when there is no host to ask.
func _is_connected() -> bool:
	return (
		multiplayer.has_multiplayer_peer()
		and (
			multiplayer.multiplayer_peer.get_connection_status()
			== MultiplayerPeer.CONNECTION_CONNECTED
		)
	)


## A phone shows one workstation at a time, so opening another closes the old one.
func _set_open_workstation(workstation: Workstation) -> void:
	if _open_workstation != workstation:
		_close_open_workstation()
	_open_workstation = workstation


## Also ends the wait: whoever closes it this way has stopped the check, or the host is gone.
func _close_open_workstation() -> void:
	_is_waiting_for_reply = false
	if _open_workstation == null:
		return
	var workstation := _open_workstation
	_open_workstation = null
	workstation.close_activity()


## The workstation keeps showing what it showed, so the player can try something else.
func _show_refusal(physical_id: StringName, refusal: WorkstationRefusal) -> void:
	_is_waiting_for_reply = false
	var workstation := get_workstation_node(physical_id)
	if workstation != null:
		workstation.show_refusal(refusal.message)
		workstation.uncover_screen()


# --- Host: helpers ---


## Returns the sender's peer id, or 0 when this is not the host or not inside an RPC.
func _get_sender_on_host() -> int:
	if not multiplayer.is_server() or _state == null:
		return 0
	return multiplayer.get_remote_sender_id()


## Returns the admitted player behind a peer id, or &"" for an unknown peer.
func _get_player_id(sender: int) -> StringName:
	if sender == 0:
		return &""
	if _find_player_id.is_valid():
		return StringName(_find_player_id.call(sender))
	return StringName(NetworkManager.get_player_id(sender))


## Returns the player who may act now, or &"" during a meeting. A phone that asked just before it
## heard about the meeting still gets a reply, which closes its workstation.
func _get_acting_player_id(sender: int) -> StringName:
	var player_id := _get_player_id(sender)
	if player_id != &"" and _is_meeting_active:
		notify_check_interrupted.rpc_id(sender)
		return &""
	return player_id


## Returns whether the player's current check is at this workstation. Both pisonets count as one.
func _is_checking_at(player_id: StringName, physical_id: StringName) -> bool:
	var workstation: WorkstationResource = _state.get_workstation_resource(physical_id)
	if workstation == null:
		return false

	return workstation.workstation_id == _state.get_workstation_id_used_by(player_id)


## Returns NONE for an unknown role, which every role rule refuses.
func _get_role(player_id: StringName) -> RoleRules.Role:
	if not _find_role.is_valid():
		return RoleRules.Role.NONE
	return _find_role.call(player_id)


func _is_voted_out(player_id: StringName) -> bool:
	return _find_voted_out.is_valid() and _find_voted_out.call(player_id)


## Returns the peer ids of every admitted player, including the host's own phone.
func _get_player_peer_ids() -> Array[int]:
	var peer_ids: Array[int] = []
	for peer_id: int in [1] + Array(multiplayer.get_peers()):
		if _get_player_id(peer_id) != &"":
			peer_ids.append(peer_id)
	return peer_ids


## Returns the peer id of a player, or 0 while they are disconnected.
func _get_peer_id(player_id: StringName) -> int:
	for peer_id: int in _get_player_peer_ids():
		if _get_player_id(peer_id) == player_id:
			return peer_id
	return 0


func _get_record_viewer_ids() -> Array[StringName]:
	return _state.get_investigating_player_ids().filter(
		func(player_id: StringName) -> bool:
			var investigation := _state.get_investigation(player_id)
			return investigation.current_phase == WorkstationInvestigation.Phase.RECORD_REVEALED
	)


## Returns every genuine record about this post at this workstation, torn ones included.
func _get_genuine_records(
	physical_id: StringName, post_id: StringName
) -> Array[WorkstationRecordResource]:
	var workstation := _state.get_workstation_resource(physical_id)
	var post := _state.get_post(post_id)
	if workstation == null or post == null or not _find_records.is_valid():
		return []
	return _find_records.call(workstation.workstation_id, post)


func _send_power_to_everyone() -> void:
	for peer_id: int in _get_player_peer_ids():
		sync_power.rpc_id(peer_id, _state.get_brownout_state().is_active())
