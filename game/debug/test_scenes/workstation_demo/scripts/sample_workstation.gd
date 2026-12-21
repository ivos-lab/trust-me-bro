class_name SampleWorkstation
extends Workstation

## Sample client-side workstation for the debug demo.
##
## Check opens the post list; picking a post starts a touch hold-to-scan bar as a placeholder
## activity. Reports actions up to the host.

# Short enough to feel responsive during testing while still requiring a deliberate hold.
const HOLD_DURATION_SEC := 1.5
const RESULT_COLORS := {
	WorkstationResult.ResultType.GREEN: Color(0.45, 0.9, 0.5),
	WorkstationResult.ResultType.YELLOW: Color(0.95, 0.85, 0.35),
	WorkstationResult.ResultType.RED: Color(0.95, 0.45, 0.45),
}

var _is_holding := false
var _held_seconds := 0.0

@onready var _open_button: Button = %OpenButton
@onready var _message_label: Label = %MessageLabel
@onready var _workstation_canvas: CanvasLayer = %WorkstationCanvas
@onready var _activity_panel: Control = $WorkstationCanvas/ActivityPanel
@onready var _post_label: Label = %PostLabel
@onready var _scan_hint_label: Label = %ScanHintLabel
@onready var _scan_bar: ProgressBar = %ScanBar
@onready var _hold_button: Button = %HoldButton
@onready var _result_label: Label = %ResultLabel
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	# An opaque panel, so the map behind the activity does not show through it.
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.16, 0.16, 0.18)
	_activity_panel.add_theme_stylebox_override("panel", panel_style)
	set_process(false)
	_scan_bar.max_value = HOLD_DURATION_SEC
	_open_button.pressed.connect(_on_open_pressed)
	_hold_button.button_down.connect(_on_hold_pressed)
	_hold_button.button_up.connect(_on_hold_released)
	_close_button.pressed.connect(cancel_check)
	_workstation_canvas.visible = false


func _process(p_delta: float) -> void:
	if not _is_holding:
		return
	_held_seconds += p_delta
	var shown := minf(_held_seconds, HOLD_DURATION_SEC)
	_scan_bar.value = shown
	_scan_hint_label.text = "Scanning... %.1f / %.1f s" % [shown, HOLD_DURATION_SEC]
	if _held_seconds >= HOLD_DURATION_SEC:
		_reset_scan()
		finish_activity()


func open_activity(p_post_label: String) -> void:
	_reset_scan()
	_message_label.text = ""
	_post_label.text = "Checking: %s" % p_post_label
	_scan_hint_label.text = "Hold the button for %.1f s to complete the check." % HOLD_DURATION_SEC
	_result_label.text = ""
	_result_label.remove_theme_color_override("font_color")
	_set_scan_controls_visible(true)
	_open_button.visible = false
	_activity_panel.visible = true
	_workstation_canvas.visible = true


func show_activity_result(p_result: WorkstationResult) -> void:
	_reset_scan()
	var color_name: String = WorkstationResult.ResultType.keys()[p_result.color]
	var segment_name: String = SituationSegmentResource.Segment.keys()[p_result.segment]
	_result_label.text = (
		"%s · %s · %s\n%s" % [color_name, segment_name, p_result.source_label, p_result.summary]
	)
	_result_label.add_theme_color_override("font_color", RESULT_COLORS[p_result.color])
	_set_scan_controls_visible(false)


func close_activity() -> void:
	_reset_scan()
	_post_label.text = ""
	_scan_hint_label.text = ""
	_result_label.text = ""
	_result_label.remove_theme_color_override("font_color")
	_workstation_canvas.visible = false
	_open_button.visible = true


func show_refusal(p_message: String) -> void:
	close_activity()
	_message_label.text = p_message


func _on_open_pressed() -> void:
	_message_label.text = ""
	_open_button.visible = false
	_activity_panel.visible = false
	_workstation_canvas.visible = true
	open_post_list()


func _on_post_list_cancelled() -> void:
	close_activity()


func _on_hold_pressed() -> void:
	_is_holding = true
	_held_seconds = 0.0
	_scan_bar.value = 0.0
	_scan_hint_label.text = "Scanning... 0.0 / %.1f s" % HOLD_DURATION_SEC
	set_process(true)


func _on_hold_released() -> void:
	if not _is_holding:
		return
	var released_at := _held_seconds
	_reset_scan()
	_scan_hint_label.text = "Released early (%.2f s). Hold until full." % released_at


func _reset_scan() -> void:
	_is_holding = false
	_held_seconds = 0.0
	set_process(false)
	if _scan_bar != null:
		_scan_bar.value = 0.0


func _set_scan_controls_visible(p_visible: bool) -> void:
	_scan_hint_label.visible = p_visible
	_scan_bar.visible = p_visible
	_hold_button.visible = p_visible
