@tool
class_name CharacterColors

# Single source of truth for playable character color IDs and placeholder swatches.
# shortcut: placeholder 6-color palette; replace with the six final colors from [A-9] once the group picks them.

const COLOR_RED := &"red"
const COLOR_BLUE := &"blue"
const COLOR_GREEN := &"green"
const COLOR_YELLOW := &"yellow"
const COLOR_PURPLE := &"purple"
const COLOR_ORANGE := &"orange"

const IDS: Array[StringName] = [
	COLOR_RED,
	COLOR_BLUE,
	COLOR_GREEN,
	COLOR_YELLOW,
	COLOR_PURPLE,
	COLOR_ORANGE,
]

const SWATCHES: Dictionary[StringName, Color] = {
	COLOR_RED: Color(0.86, 0.24, 0.24, 1.0),
	COLOR_BLUE: Color(0.22, 0.49, 0.88, 1.0),
	COLOR_GREEN: Color(0.20, 0.68, 0.36, 1.0),
	COLOR_YELLOW: Color(0.92, 0.76, 0.18, 1.0),
	COLOR_PURPLE: Color(0.60, 0.34, 0.82, 1.0),
	COLOR_ORANGE: Color(0.93, 0.52, 0.16, 1.0),
}

const FALLBACK_COLOR := Color(0.55, 0.58, 0.64, 1.0)


static func is_valid(color_id: StringName) -> bool:
	return SWATCHES.has(color_id)


static func get_color(color_id: StringName) -> Color:
	return SWATCHES.get(color_id, FALLBACK_COLOR)
