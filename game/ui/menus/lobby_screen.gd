class_name LobbyScreen
extends Control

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
	_leave_lobby_button.pressed.connect(NetworkManager.leave_lobby)
	_copy_code_button.pressed.connect(_on_copy_pressed)
	_start_match_button.pressed.connect(NetworkManager.start_match)


func _process(delta: float) -> void:
	if _copy_reset_sec > 0.0:
		_copy_reset_sec -= delta
		if _copy_reset_sec <= 0.0:
			_copy_code_button.text = "Copy"


func update_lobby(state: LobbyState) -> void:
	if state == null:
		return

	_current_code = state.lobby_code
	_lobby_code_label.text = "Lobby Code: %s" % state.lobby_code
	_player_count_label.text = "Players: %d / %d" % [state.players.size(), state.max_players]

	var local_id: String = NetworkManager.get_local_player_id()
	var is_local_host: bool = state.host_id == local_id
	var can_start: bool = LobbyRules.can_start_match(state, local_id)

	if is_local_host:
		var ips: PackedStringArray = NetworkManager.get_host_addresses()
		var ip_text: String = ", ".join(ips) if not ips.is_empty() else "127.0.0.1"
		_host_ip_label.text = "Host LAN IP: %s" % ip_text
		_host_ip_label.visible = true
	else:
		_host_ip_label.text = ""
		_host_ip_label.visible = false

	_rebuild_player_grid(state, local_id)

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


func _rebuild_player_grid(state: LobbyState, local_id: String) -> void:
	for child: Node in _player_grid.get_children():
		child.queue_free()

	for i: int in range(state.max_players):
		var seat: PanelContainer = PanelContainer.new()
		seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seat.size_flags_vertical = Control.SIZE_EXPAND_FILL
		seat.custom_minimum_size = Vector2(0.0, 96.0)

		var label: Label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 22)
		if i < state.players.size():
			var player: PlayerInfo = state.players[i]
			var tags: PackedStringArray = PackedStringArray()
			if player.is_host:
				tags.append("Host")
			if player.id == local_id:
				tags.append("You")
			var badge: String = " (%s)" % ", ".join(tags) if not tags.is_empty() else ""
			label.text = "%s%s" % [player.display_name, badge]
		else:
			label.text = "Waiting for player..."

		seat.add_child(label)
		_player_grid.add_child(seat)


func _on_copy_pressed() -> void:
	if _current_code.is_empty():
		return
	DisplayServer.clipboard_set(_current_code)
	_copy_code_button.text = "Copied!"
	_copy_reset_sec = 1.5
