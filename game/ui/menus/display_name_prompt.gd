class_name DisplayNamePrompt
extends Control
## First-launch modal that collects a valid display name before main menu use.

signal display_name_submitted(display_name: String)

@onready var _display_name_input: LineEdit = %DisplayNameInput
@onready var _continue_button: Button = %ContinueButton
@onready var _error_label: Label = %ErrorLabel


func _ready() -> void:
	_continue_button.pressed.connect(_submit_name)
	_display_name_input.text_submitted.connect(_on_text_submitted)
	_display_name_input.text_changed.connect(_on_text_changed)
	_error_label.text = ""


func open() -> void:
	_display_name_input.text = ""
	_error_label.text = ""
	visible = true


func close() -> void:
	if _display_name_input.has_focus():
		_display_name_input.release_focus()
	visible = false


func _on_text_changed(_new_text: String) -> void:
	_error_label.text = ""


func _on_text_submitted(_new_text: String) -> void:
	_submit_name()


func _submit_name() -> void:
	if not visible:
		return

	var check := LobbyRules.validate_display_name(_display_name_input.text)
	if not check.ok:
		_error_label.text = check.message
		return

	_display_name_input.text = check.value
	_error_label.text = ""
	close()
	display_name_submitted.emit(check.value)
