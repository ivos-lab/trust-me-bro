## Placeholder workstation for the demo. Its activity is a touch hold-to-scan bar.
extends Workstation


const HOLD_SECONDS: float = 1.5
const RESULT_COLORS: Dictionary = {
	WorkstationResult.ResultType.GREEN: Color(0.45, 0.9, 0.5),
	WorkstationResult.ResultType.YELLOW: Color(0.95, 0.85, 0.35),
	WorkstationResult.ResultType.RED: Color(0.95, 0.45, 0.45),
}

var _logger: Callable
var _post_label: Label
var _scan_hint_label: Label
var _scan_bar: ProgressBar
var _result_label: Label
var _check_button: Button
var _hold_button: Button
var _close_button: Button
var _is_holding: bool = false
var _held_seconds: float = 0.0


func set_logger(p_logger: Callable) -> void:
	_logger = p_logger


func _ready() -> void:
	set_process(false)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 340
	box.add_theme_constant_override("separation", 10)
	add_child(box)

	var header := _add_label(box, "Workstation (Client View)")
	header.add_theme_font_size_override("font_size", 18)

	_check_button = _add_button(box, "Check", _on_check_pressed, Vector2(220, 48))
	_post_label = _add_label(box)
	_scan_hint_label = _add_label(box)

	_scan_bar = ProgressBar.new()
	_scan_bar.min_value = 0.0
	_scan_bar.max_value = HOLD_SECONDS
	_scan_bar.value = 0.0
	_scan_bar.show_percentage = true
	_scan_bar.custom_minimum_size = Vector2(320, 28)
	box.add_child(_scan_bar)

	_hold_button = Button.new()
	_hold_button.text = "Hold to scan (%.1f s)" % HOLD_SECONDS
	_hold_button.custom_minimum_size = Vector2(240, 56)
	_hold_button.button_down.connect(_on_hold_started)
	_hold_button.button_up.connect(_on_hold_released)
	box.add_child(_hold_button)

	_result_label = _add_label(box)
	_close_button = _add_button(box, "Close", _on_close_pressed, Vector2(200, 48))
	_set_activity_visible(false)


func _process(p_delta: float) -> void:
	if not _is_holding:
		return
	_held_seconds += p_delta
	var shown: float = minf(_held_seconds, HOLD_SECONDS)
	_scan_bar.value = shown
	_scan_hint_label.text = "Scanning... %.1f / %.1f s" % [shown, HOLD_SECONDS]
	if _held_seconds >= HOLD_SECONDS:
		var completed_seconds: float = snappedf(_held_seconds, 0.01)
		_is_holding = false
		set_process(false)
		var output: Dictionary = {"held_seconds": completed_seconds}
		_log("scan complete -> finish_activity(%s)" % output)
		finish_activity(output)


func open_activity(p_post_label: String) -> void:
	_log('open_activity("%s")' % p_post_label)
	_reset_scan()
	_post_label.text = "Checking " + p_post_label
	_scan_hint_label.text = "Hold the button for %.1f s to complete the check." % HOLD_SECONDS
	_result_label.text = ""
	_result_label.remove_theme_color_override("font_color")
	_set_activity_visible(true)


func show_result(p_result: WorkstationResult) -> void:
	_reset_scan()
	var color_name: String = WorkstationResult.ResultType.keys()[p_result.color]
	_log(
		'show_result(color=%s, source="%s", post_closed=%s)'
		% [color_name, p_result.source_label, p_result.post_closed]
	)
	_result_label.text = "%s · %s\n%s" % [color_name, p_result.source_label, p_result.summary]
	if p_result.post_closed:
		_result_label.text += "\nThis post closed while you were checking it."
	_result_label.add_theme_color_override("font_color", RESULT_COLORS[p_result.color])
	_scan_hint_label.visible = false
	_scan_bar.visible = false
	_hold_button.visible = false


func close_activity() -> void:
	_log("close_activity()")
	_reset_scan()
	_post_label.text = ""
	_scan_hint_label.text = ""
	_result_label.text = ""
	_result_label.remove_theme_color_override("font_color")
	_set_activity_visible(false)


func _on_check_pressed() -> void:
	_log('request_check() -> emit check_requested(&"%s")' % workstation_id)
	request_check()


func _on_close_pressed() -> void:
	_log('cancel_check() -> emit check_cancelled(&"%s")' % workstation_id)
	cancel_check()


func _on_hold_started() -> void:
	_is_holding = true
	_held_seconds = 0.0
	_scan_bar.value = 0.0
	_scan_hint_label.text = "Scanning... 0.0 / %.1f s" % HOLD_SECONDS
	set_process(true)
	_log("hold started (target %.1f s)" % HOLD_SECONDS)


func _on_hold_released() -> void:
	if not _is_holding:
		return
	var released_at: float = _held_seconds
	_reset_scan()
	_scan_hint_label.text = "Released early (%.2f s). Hold until full." % released_at
	_log("hold released early at %.2f s -> progress reset" % released_at)


func _reset_scan() -> void:
	_is_holding = false
	_held_seconds = 0.0
	set_process(false)
	if _scan_bar != null:
		_scan_bar.value = 0.0


func _set_activity_visible(p_checking: bool) -> void:
	_check_button.visible = not p_checking
	_post_label.visible = p_checking
	_scan_hint_label.visible = p_checking
	_scan_bar.visible = p_checking
	_hold_button.visible = p_checking
	_close_button.visible = p_checking


func _add_button(
	p_box: VBoxContainer, p_text: String, p_on_pressed: Callable, p_min_size: Vector2
) -> Button:
	var button := Button.new()
	button.text = p_text
	button.custom_minimum_size = p_min_size
	button.pressed.connect(p_on_pressed)
	p_box.add_child(button)
	return button


func _add_label(p_box: VBoxContainer, p_text: String = "") -> Label:
	var label := Label.new()
	label.text = p_text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_box.add_child(label)
	return label


func _log(p_message: String) -> void:
	if _logger.is_valid():
		_logger.call("Workstation", p_message)
