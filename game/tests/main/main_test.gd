extends GdUnitTestSuite

const MAIN_SCENE := preload("res://main/main.tscn")
const HOST_ID := &"host"
const HOST_NAME := "Host"
const PLAYER_ID_FORMAT := "player_%d"
const PLAYER_NAME_FORMAT := "Player %d"
const FIXED_SEED := 42


func test_match_started_instantiates_match_immediately_with_role_reveal() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)

	main._on_match_started(_create_in_match_lobby(), RoleRules.Role.PEDDLER)

	var match_node: Match = main.get_node_or_null("Match")
	assert_object(match_node).is_not_null()
	assert_bool(match_node.is_inside_tree()).is_true()

	var role_reveal: RoleReveal = match_node.get_node("%RoleReveal")
	var main_menu: Control = main.get_node("UILayer/MainMenu")
	var lobby_screen: Control = main.get_node("UILayer/LobbyScreen")
	assert_bool(role_reveal.visible).is_true()
	assert_bool(main_menu.visible).is_false()
	assert_bool(lobby_screen.visible).is_false()


func test_loading_screen_ready_replays_role_reveal_from_suspense_view() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)

	main._on_match_started(_create_in_match_lobby(), RoleRules.Role.PEDDLER)
	var match_node: Match = main.get_node("Match")
	var role_reveal: RoleReveal = match_node.get_node("%RoleReveal")
	var suspense_view: VBoxContainer = role_reveal.get_node("%SuspenseView")
	var revealed_view: VBoxContainer = role_reveal.get_node("%RevealedView")
	suspense_view.visible = false
	revealed_view.visible = true

	main._on_loading_screen_scene_ready(Main.MATCH_SCENE)

	assert_bool(suspense_view.visible).is_true()
	assert_bool(revealed_view.visible).is_false()


func test_match_started_frees_the_lobby_scene_from_memory() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)
	var lobby := _create_in_match_lobby()
	lobby.status = LobbyState.Status.LOBBY
	main._on_lobby_entered(lobby)
	assert_object(main.get_node_or_null("LobbyMap")).is_not_null()

	lobby.status = LobbyState.Status.IN_MATCH
	main._on_match_started(lobby, RoleRules.Role.CITIZEN)
	await get_tree().process_frame

	assert_object(main.get_node_or_null("LobbyMap")).is_null()
	assert_bool(ResourceLoader.has_cached(Main.LOBBY_SCENE_PATH)).is_false()


func test_rejoin_in_match_keeps_single_match_and_dismissed_role_reveal() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)
	var lobby := _create_in_match_lobby()

	main._on_match_started(lobby, RoleRules.Role.CITIZEN)
	var match_node: Match = main.get_node("Match")
	var role_reveal: RoleReveal = match_node.get_node("%RoleReveal")
	role_reveal.continue_requested.emit()
	assert_bool(role_reveal.visible).is_false()

	main._on_lobby_entered(lobby.duplicate_state())

	var lobby_screen: Control = main.get_node("UILayer/LobbyScreen")
	assert_int(_count_match_children(main)).is_equal(1)
	assert_object(main.get_node("Match")).is_same(match_node)
	assert_bool(role_reveal.visible).is_false()
	assert_bool(lobby_screen.visible).is_false()


func test_match_ended_tears_down_match_and_role_reveal() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)

	main._on_match_started(_create_in_match_lobby(), RoleRules.Role.PEDDLER)
	var match_node: Match = main.get_node("Match")
	var role_reveal: RoleReveal = match_node.get_node("%RoleReveal")

	main._on_match_ended(LobbyRules.END_REASON_PEDDLER_OUT)

	var match_end_screen: Control = main.get_node("%MatchEndScreen")
	assert_object(main.get_node_or_null("Match")).is_null()
	assert_bool(match_end_screen.visible).is_true()

	await get_tree().process_frame

	assert_bool(is_instance_valid(match_node)).is_false()
	assert_bool(is_instance_valid(role_reveal)).is_false()


func test_lobby_closed_tears_down_match_and_shows_main_menu() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)

	main._on_match_started(_create_in_match_lobby(), RoleRules.Role.CITIZEN)
	var match_node: Match = main.get_node("Match")
	var role_reveal: RoleReveal = match_node.get_node("%RoleReveal")

	main._on_lobby_closed("Host left")

	var main_menu: Control = main.get_node("UILayer/MainMenu")
	assert_object(main.get_node_or_null("Match")).is_null()
	assert_bool(main_menu.visible).is_true()

	await get_tree().process_frame

	assert_bool(is_instance_valid(match_node)).is_false()
	assert_bool(is_instance_valid(role_reveal)).is_false()


func test_match_updates_arrive_while_role_reveal_is_visible() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)

	main._on_match_started(_create_in_match_lobby(), RoleRules.Role.CITIZEN)
	var match_node: Match = main.get_node("Match")
	var role_reveal: RoleReveal = match_node.get_node("%RoleReveal")
	var timer_label: MatchTimerLabel = match_node.get_node("%MatchTimerLabel")
	var remote_character: Character = match_node.get_node("Players/player_1")
	var moved_position := Vector2(240.0, 80.0)

	main._on_match_time_changed(125, false)
	NetworkManager.character_moved.emit(&"player_1", moved_position)

	assert_bool(role_reveal.visible).is_true()
	assert_str(timer_label.text).is_equal(MatchTimerRules.format_time(125))
	assert_vector(remote_character.target_position).is_equal(moved_position)


func test_back_to_back_match_started_keeps_exact_match_node_name() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)

	main._on_match_started(_create_in_match_lobby(), RoleRules.Role.CITIZEN)
	var first_match: Match = main.get_node("Match")

	main._on_match_started(_create_in_match_lobby(), RoleRules.Role.PEDDLER)
	var second_match: Match = main.get_node_or_null("Match")

	assert_object(second_match).is_not_null()
	assert_object(second_match).is_not_same(first_match)
	assert_str(String(second_match.name)).is_equal("Match")
	assert_int(_count_match_children(main)).is_equal(1)

	await get_tree().process_frame

	assert_bool(is_instance_valid(first_match)).is_false()


func _count_match_children(main: Main) -> int:
	var count := 0
	for child: Node in main.get_children():
		if child is Match:
			count += 1
	return count


func _create_in_match_lobby() -> LobbyState:
	var rng := RandomNumberGenerator.new()
	rng.seed = FIXED_SEED
	var lobby := LobbyRules.create_lobby(HOST_ID, HOST_NAME, rng)
	for index: int in range(1, LobbyState.DEFAULT_MIN_PLAYERS):
		LobbyRules.add_player(
			lobby,
			lobby.lobby_code,
			StringName(PLAYER_ID_FORMAT % index),
			PLAYER_NAME_FORMAT % index
		)
	lobby.status = LobbyState.Status.IN_MATCH
	return lobby
