class_name Match
extends Node

# Real match root holding MatchState (public roster with colors + private local_role).
# Future gameplay systems (level, players, workstations, timer) mount under this scene.

signal leave_requested

var match_state: MatchState = null
var _should_show_role_reveal := false
var _host_feed_started := false

# shortcut: temporary debug match roster HUD;
# replace with [A-16] Gameplay HUD and loaded situation level.
@onready var _lobby_code_label: Label = $HUD/Root/Margin/RootBox/MatchLobbyCodeLabel
@onready var _player_grid: GridContainer = $HUD/Root/Margin/RootBox/MatchPlayerGrid
@onready var _leave_button: Button = $HUD/Root/Margin/RootBox/MatchLeaveButton
@onready var _role_reveal: RoleReveal = %RoleReveal
@onready var _feed_sync: FeedSync = %FeedSync
@onready var _feed_hud: FeedHud = %FeedHud


func _ready() -> void:
	_leave_button.pressed.connect(leave_requested.emit)
	_role_reveal.continue_requested.connect(_on_role_reveal_continue)
	_feed_sync.post_landed.connect(_feed_hud.add_post)
	_feed_sync.feed_reset.connect(_on_feed_reset)
	_feed_hud.set_posts(_feed_sync.get_posts_newest_first())
	# TEMP: once PR #17 (IV-78) merges, connect MatchSync pause/resume signals to
	# _feed_sync.pause_feed() and _feed_sync.resume_feed().
	_refresh_debug_roster()
	if _should_show_role_reveal:
		_show_role_reveal()
	_start_host_feed_if_needed()


func setup(state: MatchState) -> void:
	match_state = state
	_should_show_role_reveal = (
		state != null and RoleRules.is_valid_assigned_role(state.local_role)
	)
	if is_node_ready():
		_refresh_debug_roster()
		if _should_show_role_reveal:
			_show_role_reveal()
		else:
			_role_reveal.visible = false
		_start_host_feed_if_needed()


func refresh_roster() -> void:
	if is_node_ready():
		_refresh_debug_roster()


func _show_role_reveal() -> void:
	if match_state == null:
		return
	_should_show_role_reveal = false
	_role_reveal.show_role(match_state.local_role)
	_role_reveal.visible = true


func _on_role_reveal_continue() -> void:
	_role_reveal.visible = false


func _on_feed_reset() -> void:
	_feed_hud.set_posts(_feed_sync.get_posts_newest_first())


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
