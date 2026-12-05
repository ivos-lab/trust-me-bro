class_name RoleReveal
extends Control

# Standalone private role reveal screen shown when a match starts.
# shortcut: plain unstyled role reveal controls; apply [A-3] Godot Theme and [A-15] Role reveal screen art once ready.

signal continue_requested()

const CITIZEN_DESCRIPTION := "Check posts at workstations, give verdicts, and find the Peddler."
const PEDDLER_DESCRIPTION := "Blend in, plant fakes at the pisonet, and interfere with checks."

@onready var _role_title_label: Label = $Margin/Center/Card/CardPadding/CardBox/RoleTitleLabel
@onready var _role_description_label: Label = $Margin/Center/Card/CardPadding/CardBox/RoleDescriptionLabel
@onready var _continue_button: Button = $Margin/Center/Card/CardPadding/CardBox/ContinueButton


func _ready() -> void:
	_continue_button.pressed.connect(continue_requested.emit)


func show_role(role: RoleRules.Role) -> void:
	_role_title_label.text = RoleRules.get_role_name(role)
	match role:
		RoleRules.Role.CITIZEN:
			_role_description_label.text = CITIZEN_DESCRIPTION
		RoleRules.Role.PEDDLER:
			_role_description_label.text = PEDDLER_DESCRIPTION
		_:
			_role_description_label.text = ""
