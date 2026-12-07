class_name Match
extends Node

# Real match root holding MatchState (public roster with colors + private local_role).
# Future gameplay systems (level, players, workstations, timer) mount under this scene.

signal leave_requested()

var match_state: MatchState = null

# shortcut: temporary debug match roster HUD; replace with [A-16] Gameplay HUD and loaded situation level.
@onready var _lobby_code_label: Label = $HUD/Root/Margin/RootBox/MatchLobbyCodeLabel
@onready var _player_grid: GridContainer = $HUD/Root/Margin/RootBox/MatchPlayerGrid
@onready var _leave_button: Button = $HUD/Root/Margin/RootBox/MatchLeaveButton


func _ready() -> void:
	_leave_button.pressed.connect(leave_requested.emit)
	_refresh_debug_roster()


func setup(p_match_state: MatchState) -> void:
	match_state = p_match_state
	if is_node_ready():
		_refresh_debug_roster()


func refresh_roster() -> void:
	if is_node_ready():
		_refresh_debug_roster()


func show_reconnecting() -> void:
	if is_node_ready():
		_lobby_code_label.text = "Reconnecting..."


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
