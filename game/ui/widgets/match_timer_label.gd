class_name MatchTimerLabel
extends Label

## Label that formats remaining match time or shows Paused during meetings.

const PAUSED_TEXT := "Paused"


func set_time(seconds: int, is_paused: bool) -> void:
	text = PAUSED_TEXT if is_paused else MatchTimerRules.format_time(seconds)
