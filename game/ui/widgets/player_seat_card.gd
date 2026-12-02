@tool
class_name PlayerSeatCard
extends PanelContainer

# Reusable player seat card shared by LobbyScreen and the Match debug roster.

const DEFAULT_EMPTY_TEXT := "Waiting for player..."

@export var preview_color_id: StringName = &"":
	set(value):
		preview_color_id = value
		if is_node_ready():
			_apply_preview()

@export var preview_text: String = DEFAULT_EMPTY_TEXT:
	set(value):
		preview_text = value
		if is_node_ready():
			_apply_preview()

@onready var _swatch: ColorRect = $Padding/Row/Swatch
@onready var _name_label: Label = $Padding/Row/NameLabel


func _ready() -> void:
	_apply_preview()


func set_player(player: PlayerInfo, local_player_id: String) -> void:
	if player == null:
		set_empty()
		return
	_name_label.text = _format_player_label(player, local_player_id)
	var has_color := CharacterColors.is_valid(player.color_id)
	_swatch.visible = has_color
	if has_color:
		_swatch.color = CharacterColors.get_color(player.color_id)


func set_empty(placeholder_text: String = DEFAULT_EMPTY_TEXT) -> void:
	_name_label.text = placeholder_text
	_swatch.visible = false


func _apply_preview() -> void:
	_name_label.text = preview_text
	var has_color := CharacterColors.is_valid(preview_color_id)
	_swatch.visible = has_color
	if has_color:
		_swatch.color = CharacterColors.get_color(preview_color_id)


func _format_player_label(player: PlayerInfo, local_player_id: String) -> String:
	var tags := PackedStringArray()
	if player.is_host:
		tags.append("Host")
	if player.id == local_player_id:
		tags.append("You")
	var badge := " (%s)" % ", ".join(tags) if not tags.is_empty() else ""
	return "%s%s" % [player.display_name, badge]
