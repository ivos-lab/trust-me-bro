class_name PlayHub
extends Control

## Local-play hub where players host a new lobby or join one by code.

signal back_requested
signal create_lobby_requested
signal join_lobby_requested(lobby_code: String)

var _is_busy := false

@onready var _back_button: Button = $Margin/RootBox/TopBar/BackButton
@onready var _player_name_label: Label = $Margin/RootBox/TopBar/PlayerNameLabel
@onready var _create_lobby_button: Button = get_node(
	"Margin/RootBox/PanelsRow/HostPanel/HostMargin/HostBox/CreateLobbyButton"
)
@onready var _lobby_code_input: LineEdit = get_node(
	"Margin/RootBox/PanelsRow/JoinPanel/JoinMargin/JoinBox/LobbyCodeInput"
)
@onready var _join_lobby_button: Button = get_node(
	"Margin/RootBox/PanelsRow/JoinPanel/JoinMargin/JoinBox/JoinLobbyButton"
)
@onready var _status_label: Label = $Margin/RootBox/StatusLabel


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)
	_create_lobby_button.pressed.connect(_on_create_pressed)
	_join_lobby_button.pressed.connect(_on_join_pressed)
	_lobby_code_input.text_submitted.connect(_on_code_submitted)


func prepare(display_name: String) -> void:
	_player_name_label.text = display_name
	_lobby_code_input.text = ""
	_set_busy(false)
	_status_label.text = ""


func show_error(message: String) -> void:
	_set_busy(false)
	_status_label.text = message


func _set_busy(busy: bool, join_text: String = "Join Lobby") -> void:
	_is_busy = busy
	_create_lobby_button.disabled = busy
	_join_lobby_button.disabled = busy
	_lobby_code_input.editable = not busy
	_join_lobby_button.text = join_text


func _on_back_pressed() -> void:
	_set_busy(false)
	_status_label.text = ""
	back_requested.emit()


func _on_create_pressed() -> void:
	if _is_busy:
		return
	_set_busy(true)
	_status_label.text = "Creating lobby..."
	create_lobby_requested.emit()


func _on_code_submitted(_text: String) -> void:
	_on_join_pressed()


func _on_join_pressed() -> void:
	if _is_busy:
		return

	var code_check: LobbyRules.ValidationResult = LobbyRules.validate_lobby_code(
		_lobby_code_input.text
	)
	if not code_check.ok:
		_status_label.text = code_check.message
		return

	_lobby_code_input.text = code_check.value
	_set_busy(true, "Connecting...")
	_status_label.text = "Connecting to lobby..."
	join_lobby_requested.emit(code_check.value)
