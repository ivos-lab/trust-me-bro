extends GdUnitTestSuite

const HOST_ID := &"host"
const FIXED_SEED := 42


func test_spawn_lobby_players_applies_and_updates_character_colors() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = FIXED_SEED
	var state := LobbyRules.create_lobby(HOST_ID, "Host", rng)
	var host := state.find_player(HOST_ID)
	host.color_id = CharacterColors.COLOR_GREEN

	# Load dynamically so the test never pins LobbyMap in ResourceLoader's cache.
	var lobby_scene: PackedScene = load(Main.LOBBY_SCENE_PATH)
	var lobby_map: LobbyMap = auto_free(lobby_scene.instantiate())
	lobby_map.lobby_state = state
	lobby_map.local_player_id = HOST_ID
	add_child(lobby_map)

	lobby_map.spawn_lobby_players()
	var character: Character = lobby_map.get_node("Players/%s" % HOST_ID)
	var sprite: AnimatedSprite2D = character.get_node("Character")
	assert_object(sprite.material).is_same(
		CharacterColorMaterials.get_material(CharacterColors.COLOR_GREEN)
	)

	host.color_id = CharacterColors.COLOR_ORANGE
	lobby_map.spawn_lobby_players()
	assert_object(sprite.material).is_same(
		CharacterColorMaterials.get_material(CharacterColors.COLOR_ORANGE)
	)
