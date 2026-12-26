class_name Match
extends Node

## Real match root holding MatchState (public roster with colors + private local_role).
## Future gameplay systems (level, players, workstations, timer) mount under this scene.

signal leave_requested
signal character_position_changed(position: Vector2)
# TEMP: debug meeting toggle; replace with the call-a-meeting flow.
signal debug_meeting_requested

const CHARACTER_SCENE := preload("res://gameplay/character/character.tscn")

var match_state: MatchState = null
var _should_show_role_reveal := false
var _host_feed_started := false
var _is_match_paused := false
var _local_character: Character = null

# TEMP: temporary debug match roster HUD; replace with gameplay HUD and loaded situation level.
@onready var _lobby_code_label: Label = $HUD/Root/Margin/RootBox/MatchLobbyCodeLabel
@onready var _player_grid: GridContainer = $HUD/Root/Margin/RootBox/MatchPlayerGrid
@onready var _leave_button: Button = $HUD/Root/Margin/RootBox/MatchLeaveButton
@onready var _match_timer_label: MatchTimerLabel = %MatchTimerLabel
@onready var _debug_meeting_button: Button = %DebugMeetingButton
@onready var _role_reveal: RoleReveal = %RoleReveal
@onready var _feed_sync: FeedSync = %FeedSync
@onready var _feed: Feed = %Feed
@onready var _town_map: TownMap = %TownMap
@onready var _players: Node2D = _town_map.get_players_node()
@onready var _touch_control: CanvasLayer = $TouchControl


func _ready() -> void:
	_leave_button.pressed.connect(leave_requested.emit)
	_debug_meeting_button.visible = OS.is_debug_build()
	_debug_meeting_button.pressed.connect(debug_meeting_requested.emit)
	_role_reveal.continue_requested.connect(_on_role_reveal_continue)
	_feed_sync.post_landed.connect(_feed.add_post)
	_feed_sync.feed_reset.connect(_on_feed_reset)
	NetworkManager.became_host.connect(_on_became_host)
	_feed.set_posts(_feed_sync.get_posts_newest_first())
	_refresh_debug_roster()
	_spawn_match_players()
	if _should_show_role_reveal:
		_show_role_reveal()
	else:
		_sync_local_controls()
	_start_host_feed_if_needed()


func _physics_process(_delta: float) -> void:
	if _local_character == null or _role_reveal.visible:
		return
	character_position_changed.emit(_local_character.position)


func _exit_tree() -> void:
	if NetworkManager.became_host.is_connected(_on_became_host):
		NetworkManager.became_host.disconnect(_on_became_host)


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
		_start_host_feed_if_needed()


# Updates the match clock display and pauses or resumes host feed drops on pause changes.
func set_match_time(seconds: int, paused: bool) -> void:
	_match_timer_label.set_time(seconds, paused)
	if paused == _is_match_paused:
		return
	_is_match_paused = paused
	if paused:
		_feed_sync.pause_feed()
	else:
		_feed_sync.resume_feed()


func refresh_roster() -> void:
	if is_node_ready():
		_refresh_debug_roster()
		_remove_missing_players()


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


func _on_feed_reset() -> void:
	_feed.set_posts(_feed_sync.get_posts_newest_first())


func _start_host_feed_if_needed() -> void:
	if _host_feed_started or match_state == null or not is_node_ready():
		return
	if not NetworkManager.is_host():
		return
	var situation := NetworkManager.get_host_situation()
	if situation == null:
		return
	_host_feed_started = true
	_feed_sync.setup_host(situation.posts)
	_feed_sync.start_feed()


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
	_host_feed_started = true
	_is_match_paused = paused
	_feed_sync.take_over_host(situation.posts, elapsed_sec, paused)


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
