@tool
class_name CharacterColors

## Single source of truth for playable character color IDs and final gouache palette.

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

# Warm gouache tones matched to the town map's saturation/value balance and STYLE.md.
const SWATCHES: Dictionary[StringName, Color] = {
	COLOR_RED: Color("#d44d4a"),
	COLOR_BLUE: Color("#4b8fd4"),
	COLOR_GREEN: Color("#48b87e"),
	COLOR_YELLOW: Color("#eac24c"),
	COLOR_PURPLE: Color("#9c6fd6"),
	COLOR_ORANGE: Color("#e38a42"),
}

const FALLBACK_COLOR := Color("#8c94a3")


static func is_valid(color_id: StringName) -> bool:
	return SWATCHES.has(color_id)


static func get_color(color_id: StringName) -> Color:
	return SWATCHES.get(color_id, FALLBACK_COLOR)
