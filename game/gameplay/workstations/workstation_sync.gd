class_name WorkstationSync
extends Node

## Carries workstation requests from phones to the host, and the host's replies back.
##
## The same script sits at the same path on every phone so RPCs line up. Phones only ask;
## the host works out who is asking from the sender's peer id, never from an argument, and
## replies to that peer alone. Reply RPCs run on a phone, so they use only their arguments
## and the registered workstations, never _state.

var _state: WorkstationState  # Null on every phone except the host.
var _get_match_time: Callable  # Host only. Returns match time in seconds.
var _find_player_id: Callable  # Host only. Peer id to player id; empty uses NetworkManager.
var _workstation_by_id: Dictionary[StringName, Workstation] = {}


## Host only. Match setup calls this once, before the first check.
## A real match leaves find_player_id empty; the single-device demo passes its own.
func setup_host(
	state: WorkstationState, get_match_time: Callable, find_player_id := Callable()
) -> void:
	_state = state
	_get_match_time = get_match_time
	_find_player_id = find_player_id


## Every phone. Match setup calls this once for each workstation on the map.
func register_workstation(workstation: Workstation) -> void:
	_workstation_by_id[workstation.workstation_id] = workstation
	workstation.check_requested.connect(_on_check_requested)
	workstation.activity_finished.connect(_on_activity_finished)
	workstation.check_cancelled.connect(_on_check_cancelled)


func get_workstation(workstation_id: StringName) -> Workstation:
	return _workstation_by_id.get(workstation_id, null)


# --- Host: requests ---

## Player -> Host
## Request a check from the host based off the current state of the player's
## checks
@rpc("any_peer", "call_local", "reliable")
func request_check(workstation_id: StringName, post_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_player_id(sender)
	if player_id == &"":
		return

	var previous_workstation_id := _state.get_workstation_id_used_by(player_id)

	var check_refusal := WorkstationRules.start_activity_check(
		_state, player_id, workstation_id, post_id, []
	)

	if check_refusal != null:
		reject_check.rpc_id(sender, workstation_id, check_refusal.to_dict())
		return

	# One active check per player: the new check replaced the one at the other workstation.
	if previous_workstation_id != &"" and previous_workstation_id != workstation_id:
		notify_activity_closed.rpc_id(sender, previous_workstation_id)
	accept_check.rpc_id(sender, workstation_id, _state.get_post_label(post_id))


@rpc("any_peer", "call_local", "reliable")
func request_complete(workstation_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_player_id(sender)
	if player_id == &"":
		return

	# Ignore a finish from a workstation the player is no longer checking at.
	if _state.get_workstation_id_used_by(player_id) != workstation_id:
		return

	var now: float = _get_match_time.call()
	var result := _state.complete_activity_check(player_id, now)
	if result == null:
		notify_activity_closed.rpc_id(sender, workstation_id)
		return
	notify_check_result.rpc_id(sender, result.to_dict())


@rpc("any_peer", "call_local", "reliable")
func request_cancel(workstation_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_player_id(sender)
	if player_id == &"":
		return

	# Only end the player's check if it is still running at this workstation.
	if _state.get_workstation_id_used_by(player_id) == workstation_id:
		_state.end_activity_check(player_id)
	notify_activity_closed.rpc_id(sender, workstation_id)


# --- Phone: replies from the host ---

@rpc("authority", "call_local", "reliable")
func accept_check(workstation_id: StringName, post_label: String) -> void:
	var workstation := get_workstation(workstation_id)
	if workstation == null:
		return
	workstation.open_activity(post_label)


@rpc("authority", "call_local", "reliable")
func notify_check_result(result_dict: Dictionary) -> void:
	var result := WorkstationResult.from_dict(result_dict)
	var workstation := get_workstation(result.workstation_id)
	if workstation == null:
		return
	workstation.show_activity_result(result)


@rpc("authority", "call_local", "reliable")
func reject_check(workstation_id: StringName, check_refusal_dict: Dictionary) -> void:
	var check_refusal := CheckRefusal.from_dict(check_refusal_dict)
	var workstation := get_workstation(workstation_id)
	if workstation == null:
		return
	workstation.show_refusal(check_refusal.message)


@rpc("authority", "call_local", "reliable")
func notify_activity_closed(workstation_id: StringName) -> void:
	var workstation := get_workstation(workstation_id)
	if workstation == null:
		return
	workstation.close_activity()


# --- Phone: send the player's actions to the host (peer 1) ---


func _on_check_requested(workstation_id: StringName, post_id: StringName) -> void:
	request_check.rpc_id(1, workstation_id, post_id)


func _on_activity_finished(workstation_id: StringName) -> void:
	request_complete.rpc_id(1, workstation_id)


func _on_check_cancelled(workstation_id: StringName) -> void:
	request_cancel.rpc_id(1, workstation_id)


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
