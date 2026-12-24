class_name LobbyScreen
extends Control

## Lobby screen with a phone showing the host, lobby code, and color picker, plus the start button.

signal leave_requested
signal start_match_requested
signal color_selected(color_id: StringName)

# Long enough to notice "Copied!" feedback without leaving the button stuck.
const COPY_FEEDBACK_SEC := 1.5

var _current_code := ""
var _copy_reset_sec := 0.0

@onready var _leave_lobby_button: Button = $Margin/Columns/RootBox/TopBar/LeaveLobbyButton
@onready var _host_name_label: Label = $Margin/Columns/Phone/ScreenMargin/ScreenBox/HostNameLabel
@onready var _lobby_code_label: Label = $Margin/Columns/Phone/ScreenMargin/ScreenBox/CodeRow/LobbyCodeLabel
@onready var _copy_code_button: Button = $Margin/Columns/Phone/ScreenMargin/ScreenBox/CodeRow/CopyCodeButton
@onready var _player_count_label: Label = $Margin/Columns/RootBox/TopBar/PlayerCountLabel
@onready var _color_picker: CharacterColorPicker = $Margin/Columns/Phone/ScreenMargin/ScreenBox/CharacterColorPicker
@onready var _status_hint_label: Label = $Margin/Columns/RootBox/BottomBar/StatusHintLabel
@onready var _start_match_button: Button = $Margin/Columns/RootBox/BottomBar/StartMatchButton


func _ready() -> void:
	_leave_lobby_button.pressed.connect(leave_requested.emit)
	_copy_code_button.pressed.connect(_on_copy_pressed)
	_start_match_button.pressed.connect(start_match_requested.emit)
	_color_picker.color_selected.connect(color_selected.emit)
	set_process(false)


func _process(delta: float) -> void:
	_copy_reset_sec -= delta
	if _copy_reset_sec <= 0.0:
		_reset_copy_button()


func update_lobby(state: LobbyState, local_player_id: StringName) -> void:
	if state == null:
		return

	if state.lobby_code != _current_code:
		_current_code = state.lobby_code
		_reset_copy_button()

	var host: PlayerInfo = state.find_player(state.host_id)
	_host_name_label.text = host.display_name if host != null else "-"
	_lobby_code_label.text = state.lobby_code
	_player_count_label.text = "Players: %d / %d" % [state.players.size(), state.max_players]

	var is_local_host: bool = state.host_id == local_player_id
	var can_start: bool = LobbyRules.can_start_match(state, local_player_id)

	_color_picker.update_from_lobby(state, local_player_id)

	_start_match_button.visible = is_local_host
	_start_match_button.disabled = not can_start

	if not is_local_host:
		_status_hint_label.text = "Waiting for host to start..."
	elif can_start:
		_status_hint_label.text = "Ready to start"
	else:
		var needed: int = maxi(0, state.min_players - state.players.size())
		var suffix := "player" if needed == 1 else "players"
		_status_hint_label.text = (
			"Need %d more %s to start (%d-%d)"
			% [needed, suffix, state.min_players, state.max_players]
		)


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
