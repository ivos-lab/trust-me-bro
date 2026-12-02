@tool
class_name ColorSwatchButton
extends Button

# Reusable compact swatch-only character color toggle button with an outline ring for selection.
# shortcut: placeholder color square + outline ring; replace with [A-14] and [A-9] art once ready.

signal color_picked(color_id: StringName)

const DISABLED_SWATCH_ALPHA := 0.28

@export var color_id: StringName = CharacterColors.COLOR_RED:
	set(value):
		color_id = value
		if is_node_ready():
			_apply_color()

@onready var _selection_ring: Panel = $SelectionRing
@onready var _swatch: ColorRect = $SwatchPadding/Swatch


func _ready() -> void:
	_apply_color()
	if not Engine.is_editor_hint():
		pressed.connect(_on_pressed)


func set_selection_state(is_selected: bool, is_disabled: bool) -> void:
	set_pressed_no_signal(is_selected)
	disabled = is_disabled
	_selection_ring.visible = is_selected
	_swatch.modulate.a = DISABLED_SWATCH_ALPHA if is_disabled else 1.0


func _apply_color() -> void:
	_swatch.color = CharacterColors.get_color(color_id)


func _on_pressed() -> void:
	color_picked.emit(color_id)
