class_name SampleDragWorkstation
extends Workstation

## Sample client-side workstation for the debug demo.
##
## Check opens the post list. Placeholder activity: drag the post card onto the records tray. A drop inside the tray
## finishes the activity; a drop anywhere else sends the card back to its start.

const SNAP_BACK_SEC := 0.2
const RESULT_COLORS := {
	WorkstationResult.ResultType.GREEN: Color(0.45, 0.9, 0.5),
	WorkstationResult.ResultType.YELLOW: Color(0.95, 0.85, 0.35),
	WorkstationResult.ResultType.RED: Color(0.95, 0.45, 0.45),
}

var _is_dragging := false
var _card_start_position := Vector2.ZERO

@onready var _open_button: Button = %OpenButton
@onready var _message_label: Label = %MessageLabel
@onready var _workstation_canvas: CanvasLayer = %WorkstationCanvas
@onready var _activity_panel: Control = $WorkstationCanvas/ActivityPanel
@onready var _post_label: Label = %PostLabel
@onready var _hint_label: Label = %HintLabel
@onready var _drop_zone: Panel = %DropZone
@onready var _post_card: Panel = %PostCard
@onready var _result_label: Label = %ResultLabel
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	# An opaque panel, so the map behind the activity does not show through it.
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.16, 0.16, 0.18)
	_activity_panel.add_theme_stylebox_override("panel", panel_style)
	_card_start_position = _post_card.position
	_open_button.pressed.connect(_on_open_pressed)
	_close_button.pressed.connect(cancel_check)
	_post_card.gui_input.connect(_on_card_gui_input)
	_workstation_canvas.visible = false


func open_activity(p_post_label: String) -> void:
	_message_label.text = ""
	_post_label.text = "Checking: %s" % p_post_label
	_hint_label.text = "Drag the post card onto the records tray."
	_result_label.text = ""
	_result_label.remove_theme_color_override("font_color")
	_reset_card()
	_set_drag_controls_visible(true)
	_open_button.visible = false
	_activity_panel.visible = true
	_workstation_canvas.visible = true


func show_activity_result(p_result: WorkstationResult) -> void:
	var color_name: String = WorkstationResult.ResultType.keys()[p_result.color]
	var segment_name: String = SituationSegmentResource.Segment.keys()[p_result.segment]
	_result_label.text = (
		"%s · %s · %s\n%s" % [color_name, segment_name, p_result.source_label, p_result.summary]
	)
	_result_label.add_theme_color_override("font_color", RESULT_COLORS[p_result.color])
	_set_drag_controls_visible(false)


func close_activity() -> void:
	_reset_card()
	_post_label.text = ""
	_hint_label.text = ""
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


# Touch arrives as emulated mouse events, so one handler covers finger and mouse.
func _on_card_gui_input(p_event: InputEvent) -> void:
	if p_event is InputEventMouseButton and p_event.button_index == MOUSE_BUTTON_LEFT:
		if p_event.pressed:
			_is_dragging = true
		elif _is_dragging:
			_is_dragging = false
			_drop_card()
	elif p_event is InputEventMouseMotion and _is_dragging:
		_post_card.position += p_event.relative


func _drop_card() -> void:
	var card_center: Vector2 = _post_card.get_global_rect().get_center()
	if _drop_zone.get_global_rect().has_point(card_center):
		_post_card.position = _drop_zone.position + (_drop_zone.size - _post_card.size) / 2.0
		_hint_label.text = "Filed. Reading the records..."
		finish_activity()
		return
	_hint_label.text = "Missed the tray. Drag the card onto it."
	create_tween().tween_property(_post_card, "position", _card_start_position, SNAP_BACK_SEC)


func _reset_card() -> void:
	_is_dragging = false
	if _post_card != null:
		_post_card.position = _card_start_position


func _set_drag_controls_visible(p_visible: bool) -> void:
	_hint_label.visible = p_visible
	_drop_zone.visible = p_visible
	_post_card.visible = p_visible
