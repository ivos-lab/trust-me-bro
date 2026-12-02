class_name LobbyScreen
extends Control

signal leave_requested()
signal start_match_requested()

const COPY_FEEDBACK_SEC: float = 1.5

@onready var _leave_lobby_button: Button = $Margin/RootBox/TopBar/LeaveLobbyButton
@onready var _lobby_code_label: Label = $Margin/RootBox/TopBar/CodeBox/CodeRow/LobbyCodeLabel
@onready var _copy_code_button: Button = $Margin/RootBox/TopBar/CodeBox/CodeRow/CopyCodeButton
@onready var _host_ip_label: Label = $Margin/RootBox/TopBar/CodeBox/HostIpLabel
@onready var _player_count_label: Label = $Margin/RootBox/TopBar/PlayerCountLabel
@onready var _player_grid: GridContainer = $Margin/RootBox/PlayerGrid
@onready var _status_hint_label: Label = $Margin/RootBox/BottomBar/StatusHintLabel
@onready var _start_match_button: Button = $Margin/RootBox/BottomBar/StartMatchButton

var _current_code: String = ""
var _copy_reset_sec: float = 0.0


func _ready() -> void:
	_leave_lobby_button.pressed.connect(leave_requested.emit)
	_copy_code_button.pressed.connect(_on_copy_pressed)
	_start_match_button.pressed.connect(start_match_requested.emit)
	set_process(false)


func _process(delta: float) -> void:
	_copy_reset_sec -= delta
	if _copy_reset_sec <= 0.0:
		_reset_copy_button()


func update_lobby(
	state: LobbyState,
	local_player_id: String,
	host_addresses: PackedStringArray = PackedStringArray(),
	host_notice: String = ""
) -> void:
	if state == null:
		return

	if state.lobby_code != _current_code:
		_current_code = state.lobby_code
		_reset_copy_button()

	_lobby_code_label.text = "Lobby Code: %s" % state.lobby_code
	_player_count_label.text = "Players: %d / %d" % [state.players.size(), state.max_players]

	var is_local_host: bool = state.host_id == local_player_id
	var can_start: bool = LobbyRules.can_start_match(state, local_player_id)

	# Non-LAN transports pass empty host_addresses and host_notice so this hint stays hidden.
	var host_info_text: String = ""
	if is_local_host:
		if not host_notice.is_empty() and not host_addresses.is_empty():
			host_info_text = "%s: %s" % [host_notice, ", ".join(host_addresses)]
		elif not host_notice.is_empty():
			host_info_text = host_notice
		elif not host_addresses.is_empty():
			host_info_text = "Host LAN IP: %s" % ", ".join(host_addresses)
	_host_ip_label.text = host_info_text
	_host_ip_label.visible = not host_info_text.is_empty()

	_update_player_seats(state, local_player_id)

	_start_match_button.visible = is_local_host
	_start_match_button.disabled = not can_start

	if not is_local_host:
		_status_hint_label.text = "Waiting for host to start..."
	elif can_start:
		_status_hint_label.text = "Ready to start"
	else:
		var needed: int = maxi(0, state.min_players - state.players.size())
		var suffix: String = "player" if needed == 1 else "players"
		_status_hint_label.text = "Need %d more %s to start (%d-%d)" % [needed, suffix, state.min_players, state.max_players]


# Updates the scene's Seat1-Seat6 nodes in place to avoid a 1-frame queue_free() layout jump.
func _update_player_seats(state: LobbyState, local_player_id: String) -> void:
	var seats: Array[Node] = _player_grid.get_children()
	for i: int in range(seats.size()):
		var seat: Control = seats[i] as Control
		if seat == null:
			continue
		seat.visible = i < state.max_players
		if not seat.visible:
			continue

		var label: Label = seat.get_node_or_null("Label") as Label
		if label == null:
			continue
		if i < state.players.size():
			label.text = _format_seat_label(state.players[i], local_player_id)
		else:
			label.text = "Waiting for player..."


func _format_seat_label(player: PlayerInfo, local_player_id: String) -> String:
	var tags: PackedStringArray = PackedStringArray()
	if player.is_host:
		tags.append("Host")
	if player.id == local_player_id:
		tags.append("You")
	var badge: String = " (%s)" % ", ".join(tags) if not tags.is_empty() else ""
	return "%s%s" % [player.display_name, badge]


func _on_copy_pressed() -> void:
	if _current_code.is_empty():
		return
	DisplayServer.clipboard_set(_current_code)
	_copy_code_button.text = "Copied!"
	_copy_reset_sec = COPY_FEEDBACK_SEC
	set_process(true)


func _reset_copy_button() -> void:
	_copy_reset_sec = 0.0
	_copy_code_button.text = "Copy"
	set_process(false)
