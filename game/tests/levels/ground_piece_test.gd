extends GdUnitTestSuite

const TOWN_MAP_SCENE := preload("res://levels/town_map/town_map.tscn")
const VIEW_SIZE := Vector2i(1280, 720)
const WIDE_VIEW_SIZE := Vector2i(1600, 720)
# The middle of one piece, and the corner where four pieces meet.
const PIECE_MIDDLE := Vector2(2640, 792)
const FOUR_PIECE_CORNER := Vector2(3520, 1584)
# With the view this far left, its right edge is just inside or outside the loading distance.
const BORDER_X := 3520.0
const LOADS_AT_X := BORDER_X - VIEW_SIZE.x / 2.0 - GroundPiece.LOAD_DISTANCE_PX
const RELEASES_AT_X := BORDER_X - VIEW_SIZE.x / 2.0 - GroundPiece.RELEASE_DISTANCE_PX
# Far more frames than a background load needs, so a stuck load fails instead of hanging.
const MAX_LOAD_FRAMES := 2000

var _camera: Camera2D
var _ground: Node2D


func test_only_the_piece_on_screen_is_loaded_in_the_middle_of_a_piece() -> void:
	await _open_map(PIECE_MIDDLE)

	assert_array(_find_loaded_pieces()).contains_exactly(["GroundRow1Col2"])


func test_all_four_pieces_are_ready_where_they_meet() -> void:
	await _open_map(FOUR_PIECE_CORNER)

	assert_array(_find_loaded_pieces()).contains_exactly_in_any_order(
		["GroundRow1Col2", "GroundRow1Col3", "GroundRow2Col2", "GroundRow2Col3"]
	)


func test_a_wider_screen_loads_the_pieces_it_can_see() -> void:
	# A 1280 pixel wide view stops short of the border here. A 1600 pixel wide one crosses it.
	await _open_map(Vector2(BORDER_X - 700.0, PIECE_MIDDLE.y), WIDE_VIEW_SIZE)

	assert_array(_find_loaded_pieces()).contains(["GroundRow1Col3"])


func test_the_next_piece_loads_before_it_is_on_screen() -> void:
	await _open_map(Vector2(LOADS_AT_X - 10.0, PIECE_MIDDLE.y))
	assert_array(_find_loaded_pieces()).not_contains(["GroundRow1Col3"])

	_camera.position.x = LOADS_AT_X + 10.0
	await _wait_for_picture("GroundRow1Col3")

	assert_array(_find_loaded_pieces()).contains(["GroundRow1Col3"])


func test_a_piece_is_kept_between_the_two_distances() -> void:
	await _open_map(Vector2(BORDER_X, PIECE_MIDDLE.y))

	_camera.position.x = RELEASES_AT_X + 10.0
	await _wait_frames(3)
	assert_array(_find_loaded_pieces()).contains(["GroundRow1Col3"])

	_camera.position.x = RELEASES_AT_X - 10.0
	await _wait_frames(3)
	assert_array(_find_loaded_pieces()).not_contains(["GroundRow1Col3"])


func test_a_released_picture_leaves_memory() -> void:
	await _open_map(FOUR_PIECE_CORNER)
	var path := _get_picture_path("GroundRow2Col3")
	assert_bool(ResourceLoader.has_cached(path)).is_true()

	_camera.position = PIECE_MIDDLE
	await _wait_frames(3)

	assert_bool(ResourceLoader.has_cached(path)).is_false()


func test_a_load_that_is_no_longer_needed_is_dropped() -> void:
	await _open_map(PIECE_MIDDLE)
	var piece: GroundPiece = _ground.get_node("GroundRow1Col3")

	_camera.position.x = LOADS_AT_X + 10.0
	await _wait_frames(1)
	assert_bool(piece._is_loading).is_true()
	var shown_pictures := _record_shown_pictures(piece)
	_camera.position.x = RELEASES_AT_X - 10.0
	await _wait_until_idle(piece)
	await _wait_frames(3)

	assert_array(shown_pictures).is_empty()
	assert_object(piece.texture).is_null()
	assert_bool(ResourceLoader.has_cached(_get_picture_path("GroundRow1Col3"))).is_false()


func test_a_piece_still_loads_when_the_player_turns_back_during_the_load() -> void:
	await _open_map(PIECE_MIDDLE)
	var piece: GroundPiece = _ground.get_node("GroundRow1Col3")

	_camera.position.x = LOADS_AT_X + 10.0
	await _wait_frames(1)
	assert_bool(piece._is_loading).is_true()
	_camera.position.x = RELEASES_AT_X - 10.0
	await _wait_frames(1)
	_camera.position.x = LOADS_AT_X + 10.0
	await _wait_for_picture("GroundRow1Col3")

	assert_object(piece.texture).is_not_null()


func test_closing_the_map_during_a_load_leaves_nothing_in_memory() -> void:
	await _open_map(PIECE_MIDDLE)
	var path := _get_picture_path("GroundRow1Col3")
	var piece: GroundPiece = _ground.get_node("GroundRow1Col3")
	var town_map: Node = _ground.get_parent()

	_camera.position.x = LOADS_AT_X + 10.0
	await _wait_frames(1)
	assert_bool(piece._is_loading).is_true()
	var shown_pictures := _record_shown_pictures(piece)
	town_map.get_parent().remove_child(town_map)
	assert_array(shown_pictures).is_empty()
	assert_bool(piece._is_loading).is_false()
	town_map.free()
	await _wait_frames(3)

	var status := ResourceLoader.load_threaded_get_status(path)
	assert_int(status).is_equal(ResourceLoader.THREAD_LOAD_INVALID_RESOURCE)
	assert_bool(ResourceLoader.has_cached(path)).is_false()


func test_a_piece_that_cannot_load_reports_it_and_stays_empty() -> void:
	var piece: GroundPiece = auto_free(GroundPiece.new())
	piece.region_rect = Rect2(0, 0, 100, 100)
	piece.picture_path = "res://missing_ground.png"

	var show_piece := func() -> void:
		add_child(piece)
		await _wait_frames(3)
	await assert_error(show_piece).is_push_error(
		"Ground piece could not load res://missing_ground.png"
	)

	assert_object(piece.texture).is_null()


func test_a_failed_load_is_not_reported_when_the_map_closes() -> void:
	var piece: GroundPiece = auto_free(GroundPiece.new())
	piece.picture_path = "res://missing_ground.png"
	add_child(piece)
	piece.set_process(false)
	piece._start_loading()

	remove_child(piece)

	assert_bool(piece._is_loading).is_false()
	assert_bool(piece._has_failed).is_false()


func test_a_piece_without_a_picture_path_warns_once_and_never_loads() -> void:
	var piece: GroundPiece = auto_free(GroundPiece.new())
	piece.name = "Forgotten"
	piece.region_rect = Rect2(0, 0, 100, 100)

	var show_piece := func() -> void:
		add_child(piece)
		await _wait_frames(1)
	await assert_error(show_piece).is_push_warning("Ground piece has no picture path: Forgotten")
	await assert_error(func() -> void: await _wait_frames(3)).is_success()

	assert_bool(piece._is_loading).is_false()
	assert_bool(piece._has_failed).is_false()


func _open_map(camera_position: Vector2, view_size: Vector2i = VIEW_SIZE) -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = view_size
	var town_map: TownMap = TOWN_MAP_SCENE.instantiate()
	_ground = town_map.get_node("Ground")
	_camera = Camera2D.new()
	_camera.position = camera_position
	viewport.add_child(town_map)
	viewport.add_child(_camera)
	add_child(viewport)
	await _wait_frames(3)


# Fills up each time the piece is given a picture, even one that it drops a frame later.
func _record_shown_pictures(piece: GroundPiece) -> Array[Texture2D]:
	var shown_pictures: Array[Texture2D] = []
	piece.texture_changed.connect(
		func() -> void:
			if piece.texture != null:
				shown_pictures.append(piece.texture)
	)
	return shown_pictures


func _find_loaded_pieces() -> Array[String]:
	var names: Array[String] = []
	for piece: GroundPiece in _ground.get_children():
		if piece.texture != null:
			names.append(String(piece.name))
	return names


func _get_picture_path(piece_name: String) -> String:
	var piece: GroundPiece = _ground.get_node(piece_name)
	return ResourceUID.ensure_path(piece.picture_path)


func _wait_for_picture(piece_name: String) -> void:
	var piece: GroundPiece = _ground.get_node(piece_name)
	for frame: int in range(MAX_LOAD_FRAMES):
		if piece.texture != null:
			return
		await get_tree().process_frame


func _wait_until_idle(piece: GroundPiece) -> void:
	for frame: int in range(MAX_LOAD_FRAMES):
		if not piece._is_loading:
			return
		await get_tree().process_frame


func _wait_frames(count: int) -> void:
	for frame: int in range(count):
		await get_tree().process_frame
