class_name WorkstationDebugPanel
extends CanvasLayer

## Reusable debug overlay for workstation test scenes.
##
## Displays the selected post, active host state, host trigger buttons, and per-class logs.

signal next_post_pressed
signal close_post_pressed

const CLASS_COLORS := {
	"PostResource": "#93c5fd",
	"Workstation": "#86efac",
	"WorkstationState": "#fcd34d",
	"WorkstationCheck": "#c4b5fd",
	"WorkstationResult": "#67e8f9",
}

@onready var _toggle_button: Button = %ToggleButton
@onready var _drawer_panel: PanelContainer = %DrawerPanel
@onready var _post_info_label: Label = %PostInfoLabel
@onready var _state_label: Label = %StateLabel
@onready var _next_post_button: Button = %NextPostButton
@onready var _close_post_button: Button = %ClosePostButton
@onready var _clear_log_button: Button = %ClearLogButton
@onready var _log_view: RichTextLabel = %LogView


func _ready() -> void:
	_toggle_button.pressed.connect(_on_toggle_pressed)
	_next_post_button.pressed.connect(func() -> void: next_post_pressed.emit())
	_close_post_button.pressed.connect(func() -> void: close_post_pressed.emit())
	_clear_log_button.pressed.connect(clear_log)


func update_info(p_post_text: String, p_state_text: String) -> void:
	_post_info_label.text = p_post_text
	_state_label.text = p_state_text


func append_log(p_class_name: String, p_message: String) -> void:
	var timestamp := Time.get_ticks_msec() / 1000.0
	var color_hex: String = CLASS_COLORS.get(p_class_name, "#e5e7eb")
	var safe_message := p_message.replace("[", "[lb]")
	_log_view.append_text(
		"[color=#9ca3af]%5.2fs[/color] [b][color=%s][%s][/color][/b] %s\n"
		% [timestamp, color_hex, p_class_name, safe_message]
	)
	print("[%5.2fs] [%s] %s" % [timestamp, p_class_name, p_message])


func clear_log() -> void:
	_log_view.clear()


func _on_toggle_pressed() -> void:
	_drawer_panel.visible = not _drawer_panel.visible
	_toggle_button.text = "Hide Debug" if _drawer_panel.visible else "Show Debug"
