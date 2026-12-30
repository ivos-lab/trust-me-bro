class_name VerdictBar
extends BoxContainer

## Identical verdict buttons (Share, Report, Undecided) with zero colour cues.

signal verdict_pressed(verdict: VerdictState.Verdict)

@onready var _share_button: Button = %ShareButton
@onready var _report_button: Button = %ReportButton
@onready var _undecided_button: Button = %UndecidedButton


func _ready() -> void:
	for button: Button in get_buttons():
		button.button_down.connect(UiMotion.press_button.bind(button))
	_share_button.pressed.connect(verdict_pressed.emit.bind(VerdictState.Verdict.SHARE))
	_report_button.pressed.connect(verdict_pressed.emit.bind(VerdictState.Verdict.REPORT))
	_undecided_button.pressed.connect(verdict_pressed.emit.bind(VerdictState.Verdict.UNDECIDED))


func set_enabled(is_enabled: bool) -> void:
	for button: Button in [_share_button, _report_button, _undecided_button]:
		button.disabled = not is_enabled


func get_buttons() -> Array[Button]:
	return [_share_button, _report_button, _undecided_button]
