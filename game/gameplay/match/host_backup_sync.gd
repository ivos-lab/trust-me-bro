class_name HostBackupSync
extends Node

## Keeps a private copy of the match's host-only data on the next host's phone, for host handover.
##
## Mounted at /root/Main/Match/HostBackupSync on every phone so RPC paths match. The copy holds
## secrets, so only the next host has it and nothing shows it. It has IDs only: the new host looks
## up posts and records in its own copy of the situation.

# Loses almost nothing when a host drops, without comparing the whole backup every frame.
const SEND_INTERVAL_SEC := 0.1

# Host only variables
var _create_backup: Callable  # Returns everything to copy, as one Dictionary.
var _find_next_host_peer: Callable  # Returns the next host's peer id, or 0 while there is none.
var _holder_peer_id := 0
var _sent_backup: Dictionary = {}
var _seconds_until_send := 0.0

# Next host only
var _backup: Dictionary = {}


## Host only. Compares instead of waiting to be told, so no host system can forget to report a
## change.
func _process(delta: float) -> void:
	if not _create_backup.is_valid():
		return
	_seconds_until_send -= delta
	if _seconds_until_send <= 0.0:
		_seconds_until_send = SEND_INTERVAL_SEC
		_send_if_changed()


## Host only.
func start_sending(create_backup: Callable, find_next_host_peer: Callable) -> void:
	stop()
	_create_backup = create_backup
	_find_next_host_peer = find_next_host_peer


## Host only. Sends the latest changes without waiting for the next turn. Call before a handover.
func flush_now() -> void:
	if _create_backup.is_valid():
		_send_if_changed()


## Any phone. Forgets everything: this phone rejoined, so another phone runs the match.
func stop() -> void:
	_create_backup = Callable()
	_find_next_host_peer = Callable()
	_holder_peer_id = 0
	_sent_backup = {}
	_seconds_until_send = 0.0
	_backup = {}


## New host only. Returns the old host's last copy, or an empty one if it never arrived.
func take_backup() -> Dictionary:
	var backup := _backup
	_backup = {}
	return backup


# --- Next host: messages from the host ---

@rpc("authority", "call_remote", "reliable")
func sync_backup(backup: Dictionary) -> void:
	_backup = backup


@rpc("authority", "call_remote", "reliable")
func notify_backup_discarded() -> void:
	_backup = {}


# --- Host: helpers ---


func _send_if_changed() -> void:
	var next_peer_id: int = _find_next_host_peer.call()
	if next_peer_id != _holder_peer_id:
		_discard_old_copy()
		_holder_peer_id = next_peer_id
		_sent_backup = {}
	if not _can_reach_holder():
		return

	var backup: Dictionary = _create_backup.call()
	if backup == _sent_backup:
		return
	sync_backup.rpc_id(_holder_peer_id, backup)
	_sent_backup = backup


func _discard_old_copy() -> void:
	if _can_reach_holder():
		notify_backup_discarded.rpc_id(_holder_peer_id)


## Returns false while there is no next host, and once this phone stopped hosting or lost it.
func _can_reach_holder() -> bool:
	return (
		_holder_peer_id != 0
		and multiplayer.has_multiplayer_peer()
		and multiplayer.is_server()
		and _holder_peer_id in multiplayer.get_peers()
	)
