class_name BlueRedBarSync
extends Node

## Keeps the blue/red bar the same on every phone.
##
## Mounted at /root/Main/Match/BlueRedBarSync on every phone so RPC paths match. Phones get only
## the bar itself, never whose verdict moved it. Every phone has the bar, so a new host goes on
## from its own copy and the host backup leaves it out.

signal bar_changed(blue_share: int)

var blue_share := BlueRedBarRules.START_BLUE_SHARE


func _ready() -> void:
	NetworkManager.lobby_joined.connect(_on_lobby_joined)


func _exit_tree() -> void:
	if NetworkManager.lobby_joined.is_connected(_on_lobby_joined):
		NetworkManager.lobby_joined.disconnect(_on_lobby_joined)


## Host only. Call only for verdicts that count.
func score_verdict(
	verdict: VerdictState.Verdict, is_correct: bool, workstations_checked: int
) -> void:
	var points := BlueRedBarRules.get_verdict_points(verdict, is_correct, workstations_checked)
	_set_blue_share(BlueRedBarRules.add_points(blue_share, points))
	for peer_id: int in NetworkManager.get_admitted_peer_ids():
		if peer_id > 1:
			sync_bar.rpc_id(peer_id, blue_share)


## Sends the bar to a phone that rejoined.
@rpc("any_peer", "call_remote", "reliable")
func request_bar() -> void:
	if not multiplayer.is_server():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender in NetworkManager.get_admitted_peer_ids():
		sync_bar.rpc_id(sender, blue_share)


# Reliable, because a lost update leaves a phone wrong until the next verdict.
@rpc("authority", "call_remote", "reliable")
func sync_bar(new_blue_share: int) -> void:
	_set_blue_share(new_blue_share)


func _set_blue_share(new_blue_share: int) -> void:
	if new_blue_share == blue_share:
		return
	blue_share = new_blue_share
	bar_changed.emit(blue_share)


func _on_lobby_joined(lobby: LobbyState) -> void:
	if lobby.status == LobbyState.Status.IN_MATCH and not multiplayer.is_server():
		request_bar.rpc_id(1)
