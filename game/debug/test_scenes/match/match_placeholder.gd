class_name MatchPlaceholder
extends Control

# shortcut: remove MatchPlaceholder once the real Match scene replaces it.
signal leave_requested()

@onready var _lobby_code_label: Label = $Margin/RootBox/MatchLobbyCodeLabel
@onready var _player_grid: GridContainer = $Margin/RootBox/MatchPlayerGrid
@onready var _leave_button: Button = $Margin/RootBox/MatchLeaveButton


func _ready() -> void:
	_leave_button.pressed.connect(leave_requested.emit)


func update_match(state: LobbyState) -> void:
	if state == null:
		return

	_lobby_code_label.text = "Lobby Code: %s" % state.lobby_code
	for child: Node in _player_grid.get_children():
		_player_grid.remove_child(child)
		child.queue_free()

	for player: PlayerInfo in state.players:
		var seat: PanelContainer = PanelContainer.new()
		seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seat.custom_minimum_size = Vector2(0.0, 72.0)

		var label: Label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 20)
		label.text = "%s%s" % [player.display_name, " (Host)" if player.is_host else ""]

		seat.add_child(label)
		_player_grid.add_child(seat)
