class_name Match
extends Node

# Real match root holding MatchState (public roster with colors + private local_role).
# Future gameplay systems (level, players, workstations, timer) mount under this scene.

signal leave_requested()
# shortcut: debug meeting toggle; remove with IV-111 [S-41] Call a meeting.
signal debug_meeting_requested()

var match_state: MatchState = null

# shortcut: temporary debug match roster HUD; replace with [A-16] Gameplay HUD and loaded situation level.
@onready var _lobby_code_label: Label = $HUD/Root/Margin/RootBox/MatchLobbyCodeLabel
@onready var _player_grid: GridContainer = $HUD/Root/Margin/RootBox/MatchPlayerGrid
@onready var _leave_button: Button = $HUD/Root/Margin/RootBox/MatchLeaveButton
@onready var _match_timer_label: MatchTimerLabel = %MatchTimerLabel
@onready var _debug_meeting_button: Button = $HUD/Root/Margin/RootBox/HBoxContainer/DebugMeetingButton


func _ready() -> void:
	_leave_button.pressed.connect(leave_requested.emit)
	_debug_meeting_button.visible = OS.is_debug_build()
	_debug_meeting_button.pressed.connect(debug_meeting_requested.emit)
	_refresh_debug_roster()


func setup(p_match_state: MatchState) -> void:
	match_state = p_match_state
	if is_node_ready():
		_refresh_debug_roster()


func refresh_roster() -> void:
	if is_node_ready():
		_refresh_debug_roster()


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


# Display only: MatchSync owns and ticks the timer. The reveal pause shows the frozen time; only a meeting shows "Paused".
func _process(_delta: float) -> void:
	if match_state == null or match_state.timer == null:
		return
	var timer: MatchTimerState = match_state.timer
	var is_meeting: bool = timer.pause_reasons.has(MatchTimerRules.PauseReason.MEETING)
	_match_timer_label.set_time_left_sec(timer.time_left_sec, is_meeting)
