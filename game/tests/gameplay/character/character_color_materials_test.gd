extends GdUnitTestSuite

const UNKNOWN_COLOR := &"chartreuse"


func test_every_character_color_returns_cached_material_with_matching_uniform() -> void:
	for color_id: StringName in CharacterColors.IDS:
		var first: ShaderMaterial = CharacterColorMaterials.get_material(color_id)
		var second: ShaderMaterial = CharacterColorMaterials.get_material(color_id)

		assert_object(first).is_not_null()
		assert_object(second).is_same(first)
		assert_object(first.shader).is_same(CharacterColorMaterials.COLOR_SWAP_SHADER)
		var uniform_color: Color = first.get_shader_parameter(
			CharacterColorMaterials.PARAM_TARGET_COLOR
		)
		assert_that(uniform_color).is_equal(CharacterColors.get_color(color_id))


func test_empty_and_unknown_color_ids_return_null() -> void:
	assert_object(CharacterColorMaterials.get_material(&"")).is_null()
	assert_object(CharacterColorMaterials.get_material(UNKNOWN_COLOR)).is_null()
