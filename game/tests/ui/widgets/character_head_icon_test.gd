extends GdUnitTestSuite

const HEAD_ICON_SCENE: PackedScene = preload("res://ui/widgets/character_head_icon.tscn")
const CHARACTER_SHEET_PATH := "res://assets/textures/characters/character_sheet.png"


func test_head_icon_crops_the_shared_character_sheet() -> void:
	var icon: CharacterHeadIcon = auto_free(HEAD_ICON_SCENE.instantiate())
	add_child(icon)

	var atlas := icon.texture as AtlasTexture
	assert_object(atlas).is_not_null()
	assert_str(atlas.atlas.resource_path).is_equal(CHARACTER_SHEET_PATH)
	assert_bool(atlas.region.has_area()).is_true()


func test_set_color_applies_cached_material_and_clears_on_invalid() -> void:
	var icon: CharacterHeadIcon = auto_free(HEAD_ICON_SCENE.instantiate())
	add_child(icon)

	icon.set_color(CharacterColors.COLOR_PURPLE)
	assert_object(icon.material).is_same(
		CharacterColorMaterials.get_material(CharacterColors.COLOR_PURPLE)
	)

	icon.set_color(&"")
	assert_object(icon.material).is_null()
