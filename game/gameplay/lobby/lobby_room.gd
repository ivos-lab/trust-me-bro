class_name LobbyRoom
extends Node


signal character_moved(position: Vector2)

@onready var _players: Node2D = $Players

const CHARACTER_SCENE = preload("res://gameplay/character/character.tscn")

var lobby_state: LobbyState = null
var local_character: Character = null
var local_player_id: StringName = &""


func _physics_process(_delta: float) -> void:
	if local_character == null:
		return
	character_moved.emit(local_character.position)


func spawn_lobby_players () -> void:
	if lobby_state == null:
		return

	for player:PlayerInfo in lobby_state.players:
		if _players.has_node(String(player.id)):
			continue
		var character_instance: Character = CHARACTER_SCENE.instantiate()
		character_instance.name = player.id
		
		var is_local: bool = player.id == local_player_id
		character_instance.is_local = is_local
		if character_instance.is_local:
			local_character = character_instance
			
		_players.add_child(character_instance)
	
