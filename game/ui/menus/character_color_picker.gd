class_name CharacterColorPicker
extends PanelContainer

## Standalone character color side panel composing 6 swatch-only ColorSwatchButton widgets.

signal color_selected(color_id: StringName)

var _color_buttons: Dictionary[StringName, ColorSwatchButton] = {}

@onready var _color_buttons_box: GridContainer = $Padding/Box/ColorButtons


func _ready() -> void:
	for child: Node in _color_buttons_box.get_children():
		if not (child is ColorSwatchButton):
			continue
		var button: ColorSwatchButton = child
		button.color_picked.connect(color_selected.emit)
		_color_buttons[button.color_id] = button


func update_from_lobby(state: LobbyState, local_player_id: StringName) -> void:
	if state == null:
		return

	var local_color := &""
	var taken_by_other: Dictionary[StringName, bool] = {}
	for player: PlayerInfo in state.players:
		if player.id == local_player_id:
			local_color = player.color_id
		elif not player.color_id.is_empty():
			taken_by_other[player.color_id] = true

	var locked := state.status != LobbyState.Status.LOBBY
	for color_id: StringName in _color_buttons.keys():
		var button: ColorSwatchButton = _color_buttons[color_id]
		var is_selected := color_id == local_color
		var is_disabled := locked or taken_by_other.has(color_id)
		button.set_selection_state(is_selected, is_disabled)
