@tool
class_name CharacterColorMaterials

## Shared cache of per-color ShaderMaterials so every lizard and head icon reuses one material.

const COLOR_SWAP_SHADER: Shader = preload("res://gameplay/character/character_color_swap.gdshader")
const PARAM_TARGET_COLOR := &"target_color"

static var _cache: Dictionary[StringName, ShaderMaterial] = {}


static func get_material(color_id: StringName) -> ShaderMaterial:
	if not CharacterColors.is_valid(color_id):
		return null
	if _cache.has(color_id):
		var cached: ShaderMaterial = _cache[color_id]
		if Engine.is_editor_hint():
			cached.set_shader_parameter(PARAM_TARGET_COLOR, CharacterColors.get_color(color_id))
		return cached
	var material := ShaderMaterial.new()
	material.shader = COLOR_SWAP_SHADER
	material.set_shader_parameter(PARAM_TARGET_COLOR, CharacterColors.get_color(color_id))
	_cache[color_id] = material
	return material
