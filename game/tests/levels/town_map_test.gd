extends GdUnitTestSuite

const TOWN_MAP_SCENE := preload("res://levels/town_map/town_map.tscn")
const CHARACTER_SCENE := preload("res://gameplay/character/character.tscn")
# Smaller than the thinnest wall, so the search cannot step over one.
const STEP_PX := 20
const DIRECTIONS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
# A spot inside each walk-in building, and in front of the others.
const PLACES: Dictionary[String, Vector2] = {
	"Barangay Hall door": Vector2(1120, 1240),
	"Court": Vector2(2140, 960),
	"Health Center waiting room": Vector2(3060, 1000),
	"Health Center beds": Vector2(3880, 800),
	"Pisonet A": Vector2(1260, 2200),
	"Pisonet B": Vector2(4700, 760),
	"Sari-Sari Store counter": Vector2(6100, 1220),
	"Print Shop counter": Vector2(2150, 1980),
	"Radio Booth": Vector2(2700, 2600),
	"Radio Booth behind the desk": Vector2(2460, 2340),
	"Supermarket": Vector2(4600, 2000),
	"Supermarket ATM": Vector2(5140, 1760),
	"Meeting Place": Vector2(3540, 2300),
	"Blue house gate": Vector2(5750, 2700),
}
# Each walk-in building's side wall picture, and the collision shape of the same wall.
const SIDE_WALLS: Dictionary[String, String] = {
	"HealthCenter/HealthCenterSideWallLeft": "HealthCenter/WallLeft",
	"HealthCenter/HealthCenterSideWallRight": "HealthCenter/WallRight",
	"HealthCenter/HealthCenterSideWallMiddle": "HealthCenter/WallMiddleBack",
	"PisonetA/PisonetASideWallLeft": "PisonetA/WallLeft",
	"PisonetA/PisonetASideWallRight": "PisonetA/WallRight",
	"PisonetB/PisonetBSideWallLeft": "PisonetB/WallLeft",
	"PisonetB/PisonetBSideWallRight": "PisonetB/WallRight",
	"RadioBooth/RadioBoothSideWallLeft": "RadioBooth/WallLeft",
	"RadioBooth/RadioBoothSideWallRight": "RadioBooth/WallRight",
	"Supermarket/SupermarketSideWallLeft": "Supermarket/WallLeft",
	"Supermarket/SupermarketSideWallRight": "Supermarket/WallRight",
}


func test_start_points_are_clear_of_every_shape() -> void:
	var town_map := await _create_town_map()
	var query := _create_body_query(town_map)
	var start_points: Node2D = town_map.get_node("%StartPoints")

	for start_point: Marker2D in start_points.get_children():
		assert_bool(_is_clear(town_map, query, start_point.position)).is_true()


func test_every_place_can_be_reached_from_the_start() -> void:
	var town_map := await _create_town_map()
	var reached := _find_reachable_cells(town_map)

	for place: String in PLACES:
		var cell := Vector2i((PLACES[place] / STEP_PX).round())
		(
			assert_bool(reached.has(cell))
			. override_failure_message("%s cannot be reached" % place)
			. is_true()
		)


func test_players_cannot_leave_the_map() -> void:
	var town_map := await _create_town_map()

	for cell: Vector2i in _find_reachable_cells(town_map):
		if not TownMap.CAMERA_LIMITS.has_point(cell * STEP_PX):
			fail("A player can reach %s, outside the map" % (cell * STEP_PX))
			return


# A character's tail is wider than its body, so it reaches over a wall that sorts behind it.
func test_side_walls_draw_over_a_character_standing_beside_them() -> void:
	var town_map := await _create_town_map()

	for wall: String in SIDE_WALLS:
		var picture: Sprite2D = town_map.get_node("Objects/%s" % wall)
		var body_shape: CollisionShape2D = town_map.get_node("Collision/%s" % SIDE_WALLS[wall])
		var wall_bottom := body_shape.global_position.y + body_shape.shape.get_rect().end.y
		(
			assert_float(picture.global_position.y)
			. override_failure_message("%s sorts behind a character beside it" % wall)
			. is_greater_equal(wall_bottom)
		)


func _create_town_map() -> TownMap:
	var town_map: TownMap = auto_free(TOWN_MAP_SCENE.instantiate())
	add_child(town_map)
	# The physics server only sees new shapes after a physics frame.
	await get_tree().physics_frame
	await get_tree().physics_frame
	return town_map


func _create_body_query(town_map: TownMap) -> PhysicsShapeQueryParameters2D:
	var character: Character = auto_free(CHARACTER_SCENE.instantiate())
	var body_shape: CollisionShape2D = character.get_node("CollisionShape2D")
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_shape.shape
	query.transform = town_map.global_transform * body_shape.transform
	query.collision_mask = character.collision_mask
	return query


func _is_clear(
	town_map: TownMap, query: PhysicsShapeQueryParameters2D, body_position: Vector2
) -> bool:
	query.transform.origin = body_position
	return town_map.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


# Walks a grid from the first start point, over every spot where a character's body fits.
func _find_reachable_cells(town_map: TownMap) -> Dictionary[Vector2i, bool]:
	var query := _create_body_query(town_map)
	var first_cell := Vector2i((town_map.get_start_position(0) / STEP_PX).round())
	var reached: Dictionary[Vector2i, bool] = {first_cell: true}
	var open_cells: Array[Vector2i] = [first_cell]
	# One cell past the edge is enough to show that a player can leave.
	var search_area := TownMap.CAMERA_LIMITS.grow(STEP_PX)
	while not open_cells.is_empty():
		var cell: Vector2i = open_cells.pop_back()
		for direction: Vector2i in DIRECTIONS:
			var next_cell := cell + direction
			if reached.has(next_cell) or not search_area.has_point(next_cell * STEP_PX):
				continue
			if _is_clear(town_map, query, Vector2(next_cell * STEP_PX)):
				reached[next_cell] = true
				open_cells.append(next_cell)
	return reached
