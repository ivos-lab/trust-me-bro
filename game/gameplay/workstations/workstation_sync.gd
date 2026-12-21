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
## A real match leaves p_find_player_id empty; the single-device demo passes its own.
func setup_host(
	p_state: WorkstationState, p_get_match_time: Callable, p_find_player_id := Callable()
) -> void:
	_state = p_state
	_get_match_time = p_get_match_time
	_find_player_id = p_find_player_id


## Every phone. Match setup calls this once for each workstation on the map.
func register_workstation(p_workstation: Workstation) -> void:
	_workstation_by_id[p_workstation.workstation_id] = p_workstation
	p_workstation.check_requested.connect(_on_check_requested)
	p_workstation.activity_finished.connect(_on_activity_finished)
	p_workstation.check_cancelled.connect(_on_check_cancelled)


func get_workstation(p_workstation_id: StringName) -> Workstation:
	return _workstation_by_id.get(p_workstation_id, null)


# --- Phone: send the player's actions to the host (peer 1) ---


func _on_check_requested(p_workstation_id: StringName, p_post_id: StringName) -> void:
	request_check.rpc_id(1, p_workstation_id, p_post_id)


func _on_activity_finished(p_workstation_id: StringName) -> void:
	request_complete.rpc_id(1, p_workstation_id)


func _on_check_cancelled(p_workstation_id: StringName) -> void:
	request_cancel.rpc_id(1, p_workstation_id)


# --- Host: requests ---

@rpc("any_peer", "call_local", "reliable")
func request_check(p_workstation_id: StringName, p_post_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_player_id(sender)
	if player_id == &"":
		return

	var previous_workstation_id := _state.get_workstation_id_used_by(player_id)
	var check_refusal := _state.start_activity_check(player_id, p_workstation_id, p_post_id)
	if check_refusal != null:
		show_refusal_to_player.rpc_id(sender, p_workstation_id, check_refusal.to_dict())
		return

	# One active check per player: the new check replaced the one at the other workstation.
	if previous_workstation_id != &"" and previous_workstation_id != p_workstation_id:
		close_activity_for_player.rpc_id(sender, previous_workstation_id)
	open_activity_for_player.rpc_id(sender, p_workstation_id, _state.get_post_label(p_post_id))


@rpc("any_peer", "call_local", "reliable")
func request_complete(p_workstation_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_player_id(sender)
	if player_id == &"":
		return

	# Ignore a finish from a workstation the player is no longer checking at.
	if _state.get_workstation_id_used_by(player_id) != p_workstation_id:
		return

	var now: float = _get_match_time.call()
	var result := _state.complete_activity_check(player_id, now)
	if result == null:
		close_activity_for_player.rpc_id(sender, p_workstation_id)
		return
	receive_result.rpc_id(sender, result.to_dict())


@rpc("any_peer", "call_local", "reliable")
func request_cancel(p_workstation_id: StringName) -> void:
	var sender := _get_sender_on_host()
	var player_id := _get_player_id(sender)
	if player_id == &"":
		return

	# Only end the player's check if it is still running at this workstation.
	if _state.get_workstation_id_used_by(player_id) == p_workstation_id:
		_state.end_activity_check(player_id)
	close_activity_for_player.rpc_id(sender, p_workstation_id)


# --- Phone: replies from the host ---

@rpc("authority", "call_local", "reliable")
func open_activity_for_player(p_workstation_id: StringName, p_post_label: String) -> void:
	var workstation := get_workstation(p_workstation_id)
	if workstation == null:
		return
	workstation.open_activity(p_post_label)


@rpc("authority", "call_local", "reliable")
func receive_result(p_result: Dictionary) -> void:
	var result := WorkstationResult.from_dict(p_result)
	var workstation := get_workstation(result.workstation_id)
	if workstation == null:
		return
	workstation.show_activity_result(result)


@rpc("authority", "call_local", "reliable")
func show_refusal_to_player(p_workstation_id: StringName, p_check_refusal: Dictionary) -> void:
	var check_refusal := CheckRefusal.from_dict(p_check_refusal)
	var workstation := get_workstation(p_workstation_id)
	if workstation == null:
		return
	workstation.show_refusal(check_refusal.message)


@rpc("authority", "call_local", "reliable")
func close_activity_for_player(p_workstation_id: StringName) -> void:
	var workstation := get_workstation(p_workstation_id)
	if workstation == null:
		return
	workstation.close_activity()


# --- Host: helpers ---


## Returns the sender's peer id, or 0 when this is not the host or not inside an RPC.
func _get_sender_on_host() -> int:
	if not multiplayer.is_server() or _state == null:
		return 0
	return multiplayer.get_remote_sender_id()


## Returns the admitted player behind a peer id, or &"" for an unknown peer.
func _get_player_id(p_sender: int) -> StringName:
	if p_sender == 0:
		return &""
	if _find_player_id.is_valid():
		return StringName(_find_player_id.call(p_sender))
	return StringName(NetworkManager.get_player_id(p_sender))
