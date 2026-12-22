class_name Match
extends Node

## Real match root holding MatchState (public roster with colors + private local_role).
## Future gameplay systems (level, players, workstations, timer) mount under this scene.

signal leave_requested
signal character_position_changed(position: Vector2)
# TEMP: debug meeting toggle; replace with the call-a-meeting flow.
signal debug_meeting_requested

const CHARACTER_SCENE := preload("res://gameplay/character/character.tscn")
# Spreads characters in a row so they don't all spawn on the same spot.
const CHARACTER_SPACING_PX := 150.0

var match_state: MatchState = null
var _local_character: Character = null

# TEMP: temporary debug match roster HUD; replace with gameplay HUD and loaded situation level.
@onready var _lobby_code_label: Label = $HUD/Root/Margin/RootBox/MatchLobbyCodeLabel
@onready var _player_grid: GridContainer = $HUD/Root/Margin/RootBox/MatchPlayerGrid
@onready var _leave_button: Button = $HUD/Root/Margin/RootBox/MatchLeaveButton
@onready var _match_timer_label: MatchTimerLabel = %MatchTimerLabel
@onready var _debug_meeting_button: Button = %DebugMeetingButton
@onready var _players: Node2D = $Players


func _ready() -> void:
	_leave_button.pressed.connect(leave_requested.emit)
	_debug_meeting_button.visible = OS.is_debug_build()
	_debug_meeting_button.pressed.connect(debug_meeting_requested.emit)
	_refresh_debug_roster()
	_spawn_match_players()


func _physics_process(_delta: float) -> void:
	if _local_character == null:
		return
	character_position_changed.emit(_local_character.position)


func setup(state: MatchState) -> void:
	match_state = state
	if is_node_ready():
		_refresh_debug_roster()


# Display only: the parent passes in the clock, and a meeting shows "Paused".
func set_match_time(seconds: int, paused: bool) -> void:
	_match_timer_label.set_time(seconds, paused)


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

	for player: PlayerInfo in match_state.lobby.players:
		if player.connection_state == PlayerInfo.ConnectionState.OUT:
			continue
		var character_instance: Character = CHARACTER_SCENE.instantiate()
		character_instance.name = player.id
		character_instance.position = Vector2(_players.get_child_count() * CHARACTER_SPACING_PX, 0)

		var is_mine: bool = player.id == match_state.local_player_id
		character_instance.is_local = is_mine
		character_instance.display_name = player.display_name
		if character_instance.is_local:
			_local_character = character_instance

		_players.add_child(character_instance)


func _remove_missing_players() -> void:
	if match_state == null or match_state.lobby == null:
		return
	for character: Character in _players.get_children():
		var player: PlayerInfo = match_state.lobby.find_player(character.name)
		if player == null or player.connection_state == PlayerInfo.ConnectionState.OUT:
			character.queue_free()
