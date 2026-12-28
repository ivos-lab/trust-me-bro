extends GdUnitTestSuite

const MAIN_SCENE := preload("res://main/main.tscn")
const HOST_ID := &"host"
const HOST_NAME := "Host"
const PLAYER_ID_FORMAT := "player_%d"
const PLAYER_NAME_FORMAT := "Player %d"
const FIXED_SEED := 42
const TEST_PROFILE_PATH := "user://main_test_profile.cfg"
# Covers UiMotion.fold_out() (0.25 s) plus frame headroom in headless tests.
const FOLD_OUT_TIMEOUT_MSEC := 1000


func after_test() -> void:
	for path: String in [TEST_PROFILE_PATH, TEST_PROFILE_PATH + ProfileStore.BAK_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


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


func test_display_name_modal_locks_duplicate_submit_and_syncs_main_menu() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)
	main._profile_path = TEST_PROFILE_PATH
	var main_menu: MainMenu = main.get_node("UILayer/MainMenu")
	var profile_bar: Control = main_menu.get_node("%ProfileBar")
	var lizard_corner: Control = main_menu.get_node("%LizardCorner")
	var logo: Control = main_menu.get_node("%Logo")
	main_menu.prepare_for_first_launch()
	main._set_name_modal_open(true)
	assert_bool(profile_bar.visible).is_false()
	assert_bool(lizard_corner.visible).is_false()
	var modal: DisplayNameModal = main.get_node("%DisplayNameModal")
	var submitted: Array[String] = []
	modal.display_name_submitted.connect(func(value: String) -> void: submitted.append(value))
	(modal.get_node("%DisplayNameInput") as LineEdit).text = "  Nova  "
	(modal.get_node("%ContinueButton") as Button).pressed.emit()
	(modal.get_node("%ContinueButton") as Button).pressed.emit()
	assert_bool(modal.visible).is_true()
	await await_signal_on(modal, "display_name_submitted", ["Nova"], FOLD_OUT_TIMEOUT_MSEC)
	var lizard_sprite: AnimatedSprite2D = main_menu.get_node("%LizardSprite")
	assert_int(submitted.size()).is_equal(1)
	assert_bool(modal.visible).is_false()
	assert_bool(profile_bar.visible).is_true()
	assert_bool(lizard_corner.visible).is_true()
	assert_str((main_menu.get_node("%EditNameButton") as Button).text).is_equal("Nova")
	assert_str(String(lizard_sprite.animation)).is_equal("walk")
	assert_vector(logo.offset_transform_scale).is_equal(Vector2.ONE)
	assert_int(main_menu.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)


func test_main_menu_entrance_return_edit_swap_and_cleanup_on_hide() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)
	main._profile_path = TEST_PROFILE_PATH
	var main_menu: MainMenu = main.get_node("UILayer/MainMenu")
	var lizard_corner: Control = main_menu.get_node("%LizardCorner")
	var lizard_sprite: AnimatedSprite2D = main_menu.get_node("%LizardSprite")
	var profile_bar: Control = main_menu.get_node("%ProfileBar")
	var utility_row: Control = main_menu.get_node("%UtilityRow")
	var edit_button: Button = main_menu.get_node("%EditNameButton")
	main_menu.play_entrance()
	assert_bool(lizard_corner.visible).is_true()
	assert_str(String(lizard_sprite.animation)).is_equal("walk")
	assert_float(lizard_corner.offset_transform_position.x).is_less(0.0)
	assert_float(profile_bar.modulate.a).is_equal(0.0)
	assert_float(utility_row.modulate.a).is_equal(0.0)
	main_menu.set_display_name("Player 1")
	edit_button.pressed.emit()
	assert_bool(edit_button.visible).is_false()
	(main_menu.get_node("%DisplayNameInput") as LineEdit).text = "  Ada  "
	(main_menu.get_node("%SaveNameButton") as Button).pressed.emit()
	assert_bool(edit_button.visible).is_true()
	assert_str(edit_button.text).is_equal("Ada")
	var status_note: PanelContainer = main_menu.get_node("%StatusNote")
	main_menu.show_message("Host left")
	main._on_local_requested("Ada")
	assert_bool(status_note.visible).is_false()
	main._on_play_hub_back()
	assert_bool(main_menu.visible).is_true()
	assert_bool(profile_bar.visible).is_true()
	assert_bool(lizard_corner.visible).is_true()
	assert_str(String(lizard_sprite.animation)).is_equal("idle")
	assert_vector(lizard_corner.offset_transform_position).is_equal(Vector2.ZERO)
	assert_float(profile_bar.modulate.a).is_equal(1.0)
	assert_int(profile_bar.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	main_menu.play_entrance()
	main_menu.show_message("Host left")
	main_menu.clear_message()
	edit_button.pressed.emit()
	main_menu.visible = false
	assert_bool(edit_button.visible).is_true()
	assert_bool(status_note.visible).is_false()
	assert_bool(main_menu._status_tween.is_valid()).is_false()
	assert_bool(main_menu._top_corners_tween.is_valid()).is_false()
	assert_bool(main_menu._lizard_walk_tween.is_valid()).is_false()
	assert_str(String(lizard_sprite.animation)).is_equal("idle")
	assert_vector(lizard_corner.offset_transform_position).is_equal(Vector2.ZERO)
	assert_float(profile_bar.modulate.a).is_equal(1.0)
	assert_float(utility_row.modulate.a).is_equal(1.0)
	assert_int(status_note.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	main_menu.show_message("Rejoin failed")
	assert_bool(status_note.visible).is_true()
	assert_str((main_menu.get_node("%StatusLabel") as Label).text).is_equal("Rejoin failed")


func test_play_hub_entrance_validation_busy_lock_and_hide_cleanup() -> void:
	var main: Main = auto_free(MAIN_SCENE.instantiate())
	add_child(main)
	main._profile_path = TEST_PROFILE_PATH
	var play_hub: PlayHub = main.get_node("UILayer/PlayHub")
	play_hub.join_lobby_requested.disconnect(NetworkManager.join_lobby)
	var join_codes: Array[String] = []
	play_hub.join_lobby_requested.connect(func(code: String) -> void: join_codes.append(code))

	var top_bar: Control = play_hub.get_node("%TopBar")
	var panels_row: Control = play_hub.get_node("%PanelsRow")
	var host_panel: Control = play_hub.get_node("%HostPanel")
	var join_panel: Control = play_hub.get_node("%JoinPanel")
	var create_button: Button = play_hub.get_node("%CreateLobbyButton")
	var join_button: Button = play_hub.get_node("%JoinLobbyButton")
	var code_input: LineEdit = play_hub.get_node("%LobbyCodeInput")
	var status_note: PanelContainer = play_hub.get_node("%StatusNote")
	var status_label: Label = play_hub.get_node("%StatusLabel")

	main._on_local_requested("Ada")
	assert_bool(play_hub.visible).is_true()
	assert_float(top_bar.modulate.a).is_equal(0.0)
	assert_int(top_bar.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_DISABLED)
	assert_int(panels_row.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_DISABLED)

	join_button.pressed.emit()
	assert_bool(status_note.visible).is_true()
	assert_bool(create_button.disabled).is_false()
	assert_bool(join_button.disabled).is_false()
	assert_int(join_codes.size()).is_equal(0)

	code_input.text = "k7m2p"
	code_input.caret_column = 3
	code_input.text_changed.emit(code_input.text)
	assert_str(code_input.text).is_equal("K7M2P")
	assert_int(code_input.caret_column).is_equal(3)
	code_input.text = "  k7m2p  "
	join_button.pressed.emit()
	join_button.pressed.emit()
	assert_int(join_codes.size()).is_equal(1)
	assert_str(join_codes[0]).is_equal("K7M2P")
	assert_bool(create_button.disabled).is_true()
	assert_bool(join_button.disabled).is_true()
	assert_bool(code_input.editable).is_false()
	assert_str(join_button.text).is_equal("Connecting...")

	play_hub.show_error("Lobby not found")
	assert_bool(create_button.disabled).is_false()
	assert_bool(join_button.disabled).is_false()
	assert_bool(code_input.editable).is_true()
	assert_str(join_button.text).is_equal("Join Lobby")
	assert_bool(status_note.visible).is_true()
	assert_str(status_label.text).is_equal("Lobby not found")

	play_hub.play_entrance()
	code_input.text_changed.emit("K7M2P")
	play_hub.visible = false
	assert_bool(status_note.visible).is_false()
	assert_bool(play_hub._entrance_tween.is_valid()).is_false()
	assert_bool(play_hub._top_bar_tween.is_valid()).is_false()
	assert_bool(play_hub._status_tween.is_valid()).is_false()
	assert_vector(host_panel.offset_transform_scale).is_equal(Vector2.ONE)
	assert_vector(join_panel.offset_transform_scale).is_equal(Vector2.ONE)
	assert_float(top_bar.modulate.a).is_equal(1.0)
	assert_vector(top_bar.offset_transform_position).is_equal(Vector2.ZERO)
	assert_int(top_bar.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	assert_int(panels_row.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)
	assert_int(status_note.mouse_behavior_recursive).is_equal(Control.MOUSE_BEHAVIOR_INHERITED)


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
