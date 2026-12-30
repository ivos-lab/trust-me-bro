extends GdUnitTestSuite

const CHARACTER_SCENE := preload("res://gameplay/character/character.tscn")
const LIMITS := Rect2i(10, 20, 300, 400)


func test_camera_limits_set_before_add_child_apply_when_ready() -> void:
	var character: Character = auto_free(CHARACTER_SCENE.instantiate())

	character.set_camera_limits(LIMITS)
	add_child(character)

	assert_that(_get_camera_limits(character)).is_equal(LIMITS)


func test_camera_limits_set_after_add_child_apply_at_once() -> void:
	var character: Character = auto_free(CHARACTER_SCENE.instantiate())
	add_child(character)

	character.set_camera_limits(LIMITS)

	assert_that(_get_camera_limits(character)).is_equal(LIMITS)


func test_camera_keeps_its_scene_limits_when_none_are_set() -> void:
	var character: Character = auto_free(CHARACTER_SCENE.instantiate())
	var scene_limits := _get_camera_limits(character)

	add_child(character)

	assert_that(_get_camera_limits(character)).is_equal(scene_limits)


func test_color_set_before_add_child_applies_when_ready() -> void:
	var character: Character = auto_free(CHARACTER_SCENE.instantiate())

	character.set_color(CharacterColors.COLOR_BLUE)
	add_child(character)

	var sprite: AnimatedSprite2D = character.get_node("Character")
	assert_object(sprite.material).is_same(
		CharacterColorMaterials.get_material(CharacterColors.COLOR_BLUE)
	)


func test_color_set_after_add_child_updates_and_invalid_clears_material() -> void:
	var character: Character = auto_free(CHARACTER_SCENE.instantiate())
	add_child(character)
	var sprite: AnimatedSprite2D = character.get_node("Character")

	character.set_color(CharacterColors.COLOR_RED)
	assert_object(sprite.material).is_same(
		CharacterColorMaterials.get_material(CharacterColors.COLOR_RED)
	)

	character.color_id = CharacterColors.COLOR_GREEN
	assert_object(sprite.material).is_same(
		CharacterColorMaterials.get_material(CharacterColors.COLOR_GREEN)
	)

	character.set_color(&"")
	assert_object(sprite.material).is_null()


func _get_camera_limits(character: Character) -> Rect2i:
	var camera: Camera2D = character.get_node("Camera2D")
	var start := Vector2i(camera.limit_left, camera.limit_top)
	var end := Vector2i(camera.limit_right, camera.limit_bottom)
	return Rect2i(start, end - start)
