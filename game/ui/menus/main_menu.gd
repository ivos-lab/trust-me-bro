class_name MainMenu
extends Control

signal local_requested()

# shortcut: remove PlaceholderProfileBar once a dedicated Profile scene/service exists.
@onready var _display_name_input: LineEdit = $Margin/RootBox/PlaceholderProfileBar/DisplayNameInput
@onready var _local_button: Button = $Margin/RootBox/CenterBox/ModeButtons/LocalButton
@onready var _status_label: Label = $Margin/RootBox/CenterBox/StatusLabel


func _ready() -> void:
	_display_name_input.text = NetworkManager.local_display_name
	_display_name_input.text_changed.connect(_on_name_changed)
	_local_button.pressed.connect(_on_local_pressed)
	clear_message()


func show_message(message: String) -> void:
	_status_label.text = message


func clear_message() -> void:
	_status_label.text = ""


func _on_name_changed(new_text: String) -> void:
	var trimmed: String = LobbyRules.normalize_display_name(new_text)
	if not trimmed.is_empty():
		NetworkManager.local_display_name = trimmed
		clear_message()


func _on_local_pressed() -> void:
	var check: Dictionary = LobbyRules.validate_display_name(_display_name_input.text)
	if not bool(check.get("ok", false)):
		show_message(str(check.get("message", "Please enter a display name")))
		return
	var clean_name: String = str(check["value"])
	_display_name_input.text = clean_name
	NetworkManager.local_display_name = clean_name
	clear_message()
	local_requested.emit()
