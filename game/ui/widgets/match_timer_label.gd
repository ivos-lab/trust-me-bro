class_name MatchTimerLabel
extends Label

const PAUSED_TEXT: String = "Paused"

var _shown_second: int = -1
var _shown_paused: bool = false


func set_time_left_sec(seconds: float, is_paused: bool) -> void:
	var second := maxi(0, ceili(seconds))
	if second == _shown_second and is_paused == _shown_paused:
		return

	_shown_second = second
	_shown_paused = is_paused
	text = MatchTimerRules.format_time(seconds) if not is_paused else PAUSED_TEXT
