## Placeholder workstation for the demo. Its activity is a single tap on "Run check".
extends Workstation


var _post_label: Label
var _result_label: Label
var _check_button: Button
var _run_button: Button
var _close_button: Button


func _ready() -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 360
	add_child(box)
	_check_button = _add_button(box, "Check", request_check)
	_post_label = _add_label(box)
	_run_button = _add_button(box, "Run check", func() -> void: finish_activity({}))
	_result_label = _add_label(box)
	_close_button = _add_button(box, "Close", cancel_check)
	close_activity()


func open_activity(p_post_label: String) -> void:
	_post_label.text = "Checking " + p_post_label
	_result_label.text = ""
	_show_checking(true)


func show_result(p_result: WorkstationResult) -> void:
	var color_name: String = WorkstationResult.ResultType.keys()[p_result.color]
	_result_label.text = "%s · %s\n%s" % [color_name, p_result.source_label, p_result.summary]
	if p_result.post_closed:
		_result_label.text += "\nThis post closed while you were checking it."
	_run_button.visible = false


func close_activity() -> void:
	_post_label.text = ""
	_result_label.text = ""
	_show_checking(false)


func _show_checking(p_checking: bool) -> void:
	_check_button.visible = not p_checking
	_run_button.visible = p_checking
	_close_button.visible = p_checking


func _add_button(p_box: VBoxContainer, p_text: String, p_on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = p_text
	button.custom_minimum_size = Vector2(200, 48)
	button.pressed.connect(p_on_pressed)
	p_box.add_child(button)
	return button


func _add_label(p_box: VBoxContainer) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_box.add_child(label)
	return label
