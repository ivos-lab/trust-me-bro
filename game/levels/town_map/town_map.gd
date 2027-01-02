class_name TownMap
extends Node2D

## Town level: the ground, the buildings and where characters start.
## Characters go inside the Y-sorted Objects node, so they walk in front of and behind buildings.

# The edges of the painted ground. One picture pixel is one world pixel.
const CAMERA_LIMITS := Rect2i(0, 0, 7040, 3168)

@onready var _players: Node2D = %Players
@onready var _start_points: Node2D = %StartPoints
@onready var _megaphone_pole: MegaphonePole = %MegaphonePole


func get_players_node() -> Node2D:
	return _players


# Every phone must pass the same index for the same player, so all phones agree on the start.
func get_start_position(player_index: int) -> Vector2:
	var start_point: Marker2D = _start_points.get_child(
		player_index % _start_points.get_child_count()
	)
	return start_point.position


func get_megaphone_pole() -> MegaphonePole:
	return _megaphone_pole
