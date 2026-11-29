class_name MainMenu
extends Control

signal local_requested(display_name: String)

# shortcut: remove PlaceholderProfileBar once a dedicated Profile scene/service exists.
@onready var _display_name_input: LineEdit = $Margin/RootBox/PlaceholderProfileBar/DisplayNameInput
@onready var _local_button: Button = $Margin/RootBox/CenterBox/ModeButtons/LocalButton
@onready var _status_label: Label = $Margin/RootBox/CenterBox/StatusLabel


func _ready() -> void:
	_display_name_input.text_changed.connect(_on_name_changed)
	_local_button.pressed.connect(_on_local_pressed)
	clear_message()


func set_display_name(display_name: String) -> void:
	_display_name_input.text = display_name


func show_message(message: String) -> void:
	_status_label.text = message


func clear_message() -> void:
	_status_label.text = ""


func _on_name_changed(new_text: String) -> void:
	if not LobbyRules.normalize_display_name(new_text).is_empty():
		clear_message()


func _on_local_pressed() -> void:
	var check: LobbyRules.ValidationResult = LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok:
		show_message(check.message)
		return

	_display_name_input.text = check.value
	clear_message()
	local_requested.emit(check.value)
