class_name Match
extends Node

## Real match root holding MatchState (public roster with colors + private local_role).
## Future gameplay systems (level, players, workstations, timer) mount under this scene.

signal leave_requested
signal character_position_changed(position: Vector2)
# TEMP: debug meeting toggle; replace with the call-a-meeting flow.
signal debug_meeting_requested

# TEMP: gives debug builds a workstation and mock records; replace with the level's workstations
# and the situation's records once they exist. Loaded by path so exports can leave out game/debug/.
const DEBUG_LEVEL_PATH := "res://debug/test_scenes/lost_and_found/lost_and_found_match.tscn"
const CHARACTER_SCENE := preload("res://gameplay/character/character.tscn")
const BACKUP_WORKSTATIONS := "workstations"

var match_state: MatchState = null
var _carry_state := CarryState.new()
var _should_show_role_reveal := false
var _is_host_started := false
var _is_match_paused := false
var _local_character: Character = null
var _debug_level: Node = null

# TEMP: temporary debug match roster HUD; replace with gameplay HUD and loaded situation level.
@onready var _lobby_code_label: Label = $HUD/Root/Margin/RootBox/MatchLobbyCodeLabel
@onready var _player_grid: GridContainer = $HUD/Root/Margin/RootBox/MatchPlayerGrid
@onready var _leave_button: Button = $HUD/Root/Margin/RootBox/MatchLeaveButton
@onready var _match_timer_label: MatchTimerLabel = %MatchTimerLabel
@onready var _blue_red_bar: BlueRedBar = %BlueRedBar
@onready var _blue_red_bar_sync: BlueRedBarSync = %BlueRedBarSync
@onready var _debug_meeting_button: Button = %DebugMeetingButton
@onready var _role_reveal: RoleReveal = %RoleReveal
@onready var _feed_sync: FeedSync = %FeedSync
@onready var _feed: Feed = %Feed
@onready var _carried_post_hud: CarriedPostHud = %CarriedPostHud
@onready var _town_map: TownMap = %TownMap
@onready var _players: Node2D = _town_map.get_players_node()
@onready var _workstations: MatchWorkstations = %Workstations
@onready var _host_backup: HostBackupSync = %HostBackupSync
@onready var _touch_control: CanvasLayer = $TouchControl


func _ready() -> void:
	_leave_button.pressed.connect(leave_requested.emit)
	_debug_meeting_button.visible = OS.is_debug_build()
	_debug_meeting_button.pressed.connect(debug_meeting_requested.emit)
	_role_reveal.continue_requested.connect(_on_role_reveal_continue)
	_feed_sync.post_landed.connect(_on_post_landed)
	_feed_sync.feed_reset.connect(_on_feed_reset)
	_feed.carry_requested.connect(_on_carry_requested)
	_feed.drop_requested.connect(_on_drop_requested)
	_feed.opened.connect(_carried_post_hud.collapse)
	_carried_post_hud.drop_requested.connect(_on_drop_requested)
	_carried_post_hud.open_feed_requested.connect(_feed.open)
	_workstations.setup(_feed_sync)
	_workstations.verdict_counted.connect(_blue_red_bar_sync.score_verdict)
	_workstations.post_closed.connect(_on_workstation_post_closed)
	_workstations.post_picked_from_list.connect(_on_workstation_post_picked)
	_blue_red_bar_sync.bar_changed.connect(_blue_red_bar.show_blue_percent)
	_workstations.add_workstations_from(_town_map)
	_add_debug_level()
	NetworkManager.became_host.connect(_on_became_host)
	NetworkManager.lobby_joined.connect(_on_lobby_joined)
	NetworkManager.handover_starting.connect(_host_backup.flush_now)
	_feed.set_posts(_feed_sync.get_posts_newest_first())
	_sync_carry_ui()
	_refresh_debug_roster()
	_spawn_match_players()
	if _should_show_role_reveal:
		_show_role_reveal()
	else:
		_sync_local_controls()
	_start_host_if_needed()


func _physics_process(_delta: float) -> void:
	if _local_character == null or _role_reveal.visible:
		return
	character_position_changed.emit(_local_character.position)


func _exit_tree() -> void:
	if NetworkManager.became_host.is_connected(_on_became_host):
		NetworkManager.became_host.disconnect(_on_became_host)
	if NetworkManager.lobby_joined.is_connected(_on_lobby_joined):
		NetworkManager.lobby_joined.disconnect(_on_lobby_joined)
	if NetworkManager.handover_starting.is_connected(_host_backup.flush_now):
		NetworkManager.handover_starting.disconnect(_host_backup.flush_now)


func setup(state: MatchState) -> void:
	match_state = state
	_should_show_role_reveal = (
		state != null and RoleRules.is_valid_assigned_role(state.local_role)
	)
	if is_node_ready():
		_refresh_debug_roster()
		_remove_missing_players()
		_spawn_match_players()
		if _should_show_role_reveal:
			_show_role_reveal()
		else:
			_role_reveal.visible = false
			_sync_local_controls()
		_start_host_if_needed()


# Updates the match clock display. A pause is a meeting, so it also stops feed drops and checks.
func set_match_time(seconds: int, paused: bool) -> void:
	_match_timer_label.set_time(seconds, paused)
	if paused == _is_match_paused:
		return
	_is_match_paused = paused
	_workstations.set_meeting_active(paused)
	if paused:
		_feed_sync.pause_feed()
		_feed.close()
		_carried_post_hud.collapse()
	else:
		_feed_sync.resume_feed()


func refresh_roster() -> void:
	if is_node_ready():
		_refresh_debug_roster()
		_remove_missing_players()
		if match_state != null and match_state.lobby != null:
			_workstations.update_roster(match_state.lobby)


# This phone's own character is moved by input, never by the network.
func move_character(player_id: StringName, new_position: Vector2) -> void:
	var player_path := NodePath(player_id)
	if not _players.has_node(player_path):
		return
	var character: Character = _players.get_node(player_path)

	if character.is_local:
		return

	character.target_position = new_position


func _show_role_reveal() -> void:
	if match_state == null:
		return
	_should_show_role_reveal = false
	_role_reveal.show_role(match_state.local_role)
	_role_reveal.visible = true
	_sync_local_controls()


func _on_role_reveal_continue() -> void:
	_role_reveal.visible = false
	_sync_local_controls()


func _sync_local_controls() -> void:
	var controls_enabled := not _role_reveal.visible
	_touch_control.visible = controls_enabled
	if _local_character != null:
		_local_character.set_physics_process(controls_enabled)
		if not controls_enabled:
			_local_character.velocity = Vector2.ZERO


func _on_post_landed(post: FeedPost) -> void:
	_feed.add_post(post)
	_sync_carry_ui()


func _on_feed_reset() -> void:
	var posts := _feed_sync.get_posts_newest_first()
	var landed_ids: Array[StringName] = []
	for post: FeedPost in posts:
		landed_ids.append(post.id)
	_carry_state.reconcile(landed_ids, _workstations.get_closed_post_ids())
	_feed.set_posts(posts)
	_sync_carry_ui()


func _on_carry_requested(post_id: StringName) -> void:
	_carry_post(post_id)


func _on_drop_requested() -> void:
	if _carry_state.drop():
		_sync_carry_ui()


func _on_workstation_post_picked(post_id: StringName) -> void:
	_carry_post(post_id)


func _on_workstation_post_closed(post_id: StringName) -> void:
	_carry_state.clear_if_matches(post_id)
	_sync_carry_ui()


func _carry_post(post_id: StringName) -> void:
	if _feed_sync.get_post(post_id) == null:
		return
	if _carry_state.carry(post_id, _workstations.is_post_closed(post_id)):
		_sync_carry_ui()


func _sync_carry_ui() -> void:
	var carried_id := _carry_state.get_carried_post_id()
	var carried_post: FeedPost = _feed_sync.get_post(carried_id) if carried_id != &"" else null
	var closed_ids := _workstations.get_closed_post_ids()
	var has_open_posts := false
	for post: FeedPost in _feed_sync.get_posts_newest_first():
		if post.id not in closed_ids:
			has_open_posts = true
			break
	_feed.set_closed_post_ids(closed_ids)
	_feed.set_carried_post_id(carried_id)
	_carried_post_hud.set_carried_post(carried_post)
	_carried_post_hud.set_has_open_posts(has_open_posts)
	_workstations.set_carried_post_id(carried_id)


func _start_host_if_needed() -> void:
	if _is_host_started or match_state == null or not is_node_ready():
		return
	if not NetworkManager.is_host():
		return
	var situation := NetworkManager.get_host_situation()
	if situation == null:
		return
	_is_host_started = true
	# Workstations go first, so they are ready for the posts that land right away.
	_workstations.start_host(
		situation.posts, _get_genuine_records(situation), _get_fake_records(situation)
	)
	_feed_sync.setup_host(situation.posts)
	_feed_sync.start_feed()
	_start_host_backup()


func _on_became_host() -> void:
	if not is_node_ready() or not NetworkManager.is_host():
		return
	var situation := NetworkManager.get_host_situation()
	if situation == null:
		return
	var paused := NetworkManager.is_match_paused()
	var elapsed_sec := maxf(
		MatchTimerRules.MATCH_DURATION_SEC - float(NetworkManager.get_match_seconds_left()), 0.0
	)
	_is_host_started = true
	_is_match_paused = paused
	var backup := _host_backup.take_backup()
	_workstations.take_over_host(
		situation.posts,
		_get_genuine_records(situation),
		_get_fake_records(situation),
		paused,
		backup.get(BACKUP_WORKSTATIONS, {})
	)
	_feed_sync.take_over_host(situation.posts, elapsed_sec, paused)
	_start_host_backup()


# This phone dropped and came back. If it was the host, another phone runs the match now.
func _on_lobby_joined(lobby: LobbyState) -> void:
	if lobby.status != LobbyState.Status.IN_MATCH or NetworkManager.is_host():
		return
	_host_backup.stop()
	_workstations.rejoin_as_client()


func _start_host_backup() -> void:
	_host_backup.start_sending(_create_host_backup, NetworkManager.get_next_host_peer_id)


# Host only. Each system that keeps host-only data adds one entry here and takes it back in
# _on_became_host().
func _create_host_backup() -> Dictionary:
	return {BACKUP_WORKSTATIONS: _workstations.create_backup()}


func _add_debug_level() -> void:
	if not OS.is_debug_build() or not ResourceLoader.exists(DEBUG_LEVEL_PATH):
		return
	var debug_level_scene: PackedScene = load(DEBUG_LEVEL_PATH)
	_debug_level = debug_level_scene.instantiate()
	add_child(_debug_level)
	_workstations.add_workstations_from(_debug_level)


# TEMP: only mock records exist; return the situation's own records once IV-198 merges.
func _get_genuine_records(situation: SituationResource) -> Array[WorkstationRecordResource]:
	if _debug_level == null:
		return []
	return _debug_level.call(&"create_mock_records", situation.posts)


# TEMP: no fake records exist; return the situation's own fake records once IV-198 merges.
func _get_fake_records(_situation: SituationResource) -> Array[WorkstationRecordResource]:
	return []


# Privacy invariant: never render match_state.local_role in this HUD.
func _refresh_debug_roster() -> void:
	if match_state == null or match_state.lobby == null:
		return

	var lobby := match_state.lobby
	_lobby_code_label.text = "Lobby Code: %s" % lobby.lobby_code
	var seats: Array[Node] = _player_grid.get_children()
	for i: int in range(seats.size()):
		if not (seats[i] is PlayerSeatCard):
			continue
		var seat: PlayerSeatCard = seats[i]
		var has_player := i < lobby.players.size()
		seat.visible = has_player
		if has_player:
			seat.set_player(lobby.players[i], match_state.local_player_id)


func _spawn_match_players() -> void:
	if match_state == null or match_state.lobby == null:
		return

	_local_character = null
	for index: int in range(match_state.lobby.players.size()):
		var player: PlayerInfo = match_state.lobby.players[index]
		if player.connection_state == PlayerInfo.ConnectionState.OUT:
			continue
		var is_mine: bool = player.id == match_state.local_player_id
		var existing: Character = _players.get_node_or_null(NodePath(String(player.id)))
		if existing != null:
			existing.is_local = is_mine
			if is_mine:
				_local_character = existing
			else:
				existing.set_physics_process(true)
			continue
		var character_instance: Character = CHARACTER_SCENE.instantiate()
		character_instance.name = player.id
		character_instance.position = _town_map.get_start_position(index)
		character_instance.is_local = is_mine
		character_instance.display_name = player.display_name
		if is_mine:
			_local_character = character_instance

		_players.add_child(character_instance)
		character_instance.set_camera_limits(TownMap.CAMERA_LIMITS)


func _remove_missing_players() -> void:
	if match_state == null or match_state.lobby == null:
		return
	for character: Character in _players.get_children():
		var player: PlayerInfo = match_state.lobby.find_player(character.name)
		if player == null or player.connection_state == PlayerInfo.ConnectionState.OUT:
			if character == _local_character:
				_local_character = null
			_players.remove_child(character)
			character.queue_free()
