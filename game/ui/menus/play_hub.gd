class_name PlayHub
extends Control

signal back_requested()

@onready var _back_button: Button = $Margin/RootBox/TopBar/BackButton
@onready var _player_name_label: Label = $Margin/RootBox/TopBar/PlayerNameLabel
@onready var _create_lobby_button: Button = $Margin/RootBox/PanelsRow/HostPanel/HostMargin/HostBox/CreateLobbyButton
@onready var _lobby_code_input: LineEdit = $Margin/RootBox/PanelsRow/JoinPanel/JoinMargin/JoinBox/LobbyCodeInput
@onready var _host_ip_input: LineEdit = $Margin/RootBox/PanelsRow/JoinPanel/JoinMargin/JoinBox/HostIpInput
@onready var _join_lobby_button: Button = $Margin/RootBox/PanelsRow/JoinPanel/JoinMargin/JoinBox/JoinLobbyButton
@onready var _status_label: Label = $Margin/RootBox/StatusLabel

var _is_busy: bool = false


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)
	_create_lobby_button.pressed.connect(_on_create_pressed)
	_join_lobby_button.pressed.connect(_on_join_pressed)
	_lobby_code_input.text_submitted.connect(_on_code_submitted)

	NetworkManager.join_failed.connect(_on_join_failed)
	NetworkManager.lobby_created.connect(_on_lobby_entered)
	NetworkManager.lobby_joined.connect(_on_lobby_entered)


func prepare() -> void:
	_player_name_label.text = NetworkManager.local_display_name
	_set_busy(false)
	_status_label.text = ""


func _set_busy(busy: bool, join_text: String = "Join Lobby") -> void:
	_is_busy = busy
	_create_lobby_button.disabled = busy
	_join_lobby_button.disabled = busy
	_lobby_code_input.editable = not busy
	_host_ip_input.editable = not busy
	_join_lobby_button.text = join_text


func _on_back_pressed() -> void:
	if _is_busy:
		_set_busy(false)
		NetworkManager.leave_lobby()
	_status_label.text = ""
	back_requested.emit()


func _on_create_pressed() -> void:
	if _is_busy:
		return
	_set_busy(true)
	_status_label.text = "Creating lobby..."
	NetworkManager.create_lobby()


func _on_code_submitted(_text: String) -> void:
	_on_join_pressed()


func _on_join_pressed() -> void:
	if _is_busy:
		return
	var code: String = LobbyRules.normalize_code(_lobby_code_input.text)
	_lobby_code_input.text = code
	if code.is_empty():
		_status_label.text = "Please enter a lobby code"
		return
	var host_ip: String = _host_ip_input.text.strip_edges()
	_host_ip_input.text = host_ip
	_set_busy(true, "Connecting...")
	_status_label.text = "Connecting to lobby..."
	NetworkManager.join_lobby(code, "", host_ip)


func _on_join_failed(_code: String, message: String) -> void:
	if not visible:
		return
	_set_busy(false)
	_status_label.text = message


func _on_lobby_entered(_state: LobbyState) -> void:
	_set_busy(false)
	_status_label.text = ""
