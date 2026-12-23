class_name WorkstationDebugPanel
extends CanvasLayer

## Reusable debug overlay for workstation test scenes.
##
## Displays the posts on offer, active host state, and per-class logs.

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
@onready var _clear_log_button: Button = %ClearLogButton
@onready var _log_view: RichTextLabel = %LogView


func _ready() -> void:
	_toggle_button.pressed.connect(_on_toggle_pressed)
	_clear_log_button.pressed.connect(clear_log)


func update_info(post_text: String, state_text: String) -> void:
	_post_info_label.text = post_text
	_state_label.text = state_text


func append_log(source_name: String, message: String) -> void:
	var timestamp := Time.get_ticks_msec() / 1000.0
	var color_hex: String = CLASS_COLORS.get(source_name, "#e5e7eb")
	var safe_message := message.replace("[", "[lb]")
	_log_view.append_text(
		(
			"[color=#9ca3af]%5.2fs[/color] [b][color=%s][%s][/color][/b] %s\n"
			% [timestamp, color_hex, source_name, safe_message]
		)
	)
	print("[%5.2fs] [%s] %s" % [timestamp, source_name, message])


func clear_log() -> void:
	_log_view.clear()


func _on_toggle_pressed() -> void:
	_drawer_panel.visible = not _drawer_panel.visible
	_toggle_button.text = "Hide Debug" if _drawer_panel.visible else "Show Debug"
