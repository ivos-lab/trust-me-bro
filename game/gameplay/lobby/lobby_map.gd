class_name LobbyMap
extends Node2D

signal character_position_changed(position: Vector2)

const CHARACTER_SCENE = preload("res://gameplay/character/character.tscn")

var lobby_state: LobbyState = null
var local_character: Character = null
var local_player_id: StringName = &""

@onready var _players: Node2D = $Players
@onready var _spawn_points: Node2D = $SpawnPoints


func _physics_process(_delta: float) -> void:
	if local_character == null:
		return
	character_position_changed.emit(local_character.position)


func spawn_lobby_players() -> void:
	if lobby_state == null:
		return

	for i: int in lobby_state.players.size():
		var player: PlayerInfo = lobby_state.players[i]
		var existing: Character = _players.get_node_or_null(NodePath(String(player.id)))
		if existing != null:
			existing.set_color(player.color_id)
			continue
		var character_instance: Character = CHARACTER_SCENE.instantiate()
		character_instance.name = player.id

		var is_local: bool = player.id == local_player_id
		character_instance.is_local = is_local
		character_instance.display_name = player.display_name
		character_instance.set_color(player.color_id)
		if character_instance.is_local:
			local_character = character_instance

		character_instance.position = _get_spawn_position(i)
		_players.add_child(character_instance)


## Roster order picks the marker, so every phone gives a player the same spot.
func _get_spawn_position(player_index: int) -> Vector2:
	var marker: Marker2D = _spawn_points.get_child(player_index % _spawn_points.get_child_count())
	return marker.position


func move_character(player_id: String, new_position: Vector2) -> void:
	if not _players.has_node(player_id):
		return

	var character: Character = _players.get_node(player_id)

	if character.is_local:
		return
	character.target_position = new_position


func remove_missing_players() -> void:
	if lobby_state == null:
		return

	for character: Character in _players.get_children():
		if not lobby_state.has_player(character.name):
			character.queue_free()
