@tool
class_name PlayerSeatCard
extends PanelContainer

## Reusable player seat card shared by LobbyScreen and the Match debug roster.

const DEFAULT_EMPTY_TEXT := "Waiting for player..."

@export var preview_color_id := &"":
	set(value):
		preview_color_id = value
		if is_node_ready():
			_apply_preview()

@export var preview_text := DEFAULT_EMPTY_TEXT:
	set(value):
		preview_text = value
		if is_node_ready():
			_apply_preview()

@onready var _swatch: ColorRect = $Padding/Row/Swatch
@onready var _name_label: Label = $Padding/Row/NameLabel


func _ready() -> void:
	_apply_preview()


func set_player(player: PlayerInfo, local_player_id: StringName) -> void:
	if player == null:
		set_empty()
		return
	_name_label.text = _format_player_label(player, local_player_id)
	_apply_swatch(player.color_id)


func set_empty(placeholder_text: String = DEFAULT_EMPTY_TEXT) -> void:
	_name_label.text = placeholder_text
	_swatch.visible = false


func _apply_preview() -> void:
	_name_label.text = preview_text
	_apply_swatch(preview_color_id)


func _apply_swatch(color_id: StringName) -> void:
	var has_color := CharacterColors.is_valid(color_id)
	_swatch.visible = has_color
	if has_color:
		_swatch.color = CharacterColors.get_color(color_id)


func _format_player_label(player: PlayerInfo, local_player_id: StringName) -> String:
	var tags := PackedStringArray()
	if player.is_host:
		tags.append("Host")
	if player.id == local_player_id:
		tags.append("You")
	if (
		player.connection_state == PlayerInfo.ConnectionState.RECONNECTING
		and not player.is_handing_over
	):
		tags.append("Reconnecting")
	elif player.connection_state == PlayerInfo.ConnectionState.OUT:
		tags.append("Out")
	var badge := " (%s)" % ", ".join(tags) if not tags.is_empty() else ""
	return "%s%s" % [player.display_name, badge]
