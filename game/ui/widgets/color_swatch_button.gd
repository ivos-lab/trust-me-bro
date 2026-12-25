@tool
class_name ColorSwatchButton
extends Button

## Reusable compact swatch-only character color button with an outline ring for selection.

# TEMP: placeholder color square and outline ring; replace with final swatch art once ready.

signal color_picked(color_id: StringName)

# Desaturates taken swatches so unavailable colors read clearly as grayed out.
const DISABLED_SWATCH_DESATURATION := 0.85
# Dims taken swatches while keeping the grid cell visible against the picker panel.
const DISABLED_SWATCH_ALPHA := 0.35

@export var color_id: StringName = CharacterColors.COLOR_RED:
	set(value):
		color_id = value
		if is_node_ready():
			_apply_color()

var _is_selected := false

@onready var _selection_ring: Panel = $SelectionRing
@onready var _taken_mark: TextureRect = $TakenMark
@onready var _swatch: ColorRect = $SwatchPadding/Swatch


func _ready() -> void:
	_apply_color()
	if not Engine.is_editor_hint():
		pressed.connect(_on_pressed)


func set_selection_state(is_selected: bool, is_disabled: bool) -> void:
	_is_selected = is_selected
	disabled = is_disabled
	_selection_ring.visible = is_selected
	_taken_mark.visible = is_disabled and not is_selected
	_apply_color()


func _apply_color() -> void:
	var base_color := CharacterColors.get_color(color_id)
	if disabled:
		var lum := base_color.get_luminance()
		var taken_color := base_color.lerp(Color(lum, lum, lum, 1.0), DISABLED_SWATCH_DESATURATION)
		taken_color.a = DISABLED_SWATCH_ALPHA
		_swatch.color = taken_color
	else:
		_swatch.color = base_color


func _on_pressed() -> void:
	if _is_selected:
		return
	color_picked.emit(color_id)
