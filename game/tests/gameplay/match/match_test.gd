extends GdUnitTestSuite

const MATCH_SCENE := preload("res://gameplay/match/match.tscn")
const HOST_ID := &"host"
const HOST_NAME := "Host"
const PLAYER_ID_FORMAT := "player_%d"
const PLAYER_NAME_FORMAT := "Player %d"
const FIXED_SEED := 42
const PLAYERS_PATH := "TownMap/Objects/Players"
# Covers UiMotion.fold_out() (0.25 s) plus frame headroom in headless tests.
const CONTINUE_TIMEOUT_MSEC := 1000


func test_role_reveal_overlay_sits_above_hud_and_starts_hidden() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	add_child(match_scene)

	var hud: CanvasLayer = match_scene.get_node("HUD")
	var overlay: CanvasLayer = match_scene.get_node("RoleRevealOverlay")
	var role_reveal: RoleReveal = match_scene.get_node("%RoleReveal")

	assert_int(overlay.layer).is_greater(hud.layer)
	assert_bool(role_reveal.visible).is_false()


func test_setup_before_ready_shows_local_role_and_hides_role_from_hud() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	var state := _create_match_state(RoleRules.Role.PEDDLER)
	match_scene.setup(state)
	add_child(match_scene)

	var role_reveal: RoleReveal = match_scene.get_node("%RoleReveal")
	var title_label: Label = role_reveal.get_node("%RoleTitleLabel")

	assert_bool(role_reveal.visible).is_true()
	assert_str(title_label.text).is_equal("Peddler")
	_assert_hud_contains_no_role_text(match_scene.get_node("HUD"))


func test_setup_after_ready_shows_local_role() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	add_child(match_scene)
	var state := _create_match_state(RoleRules.Role.CITIZEN)
	match_scene.setup(state)

	var role_reveal: RoleReveal = match_scene.get_node("%RoleReveal")
	var title_label: Label = role_reveal.get_node("%RoleTitleLabel")
	var players: Node2D = match_scene.get_node(PLAYERS_PATH)

	assert_bool(role_reveal.visible).is_true()
	assert_str(title_label.text).is_equal("Citizen")
	assert_int(players.get_child_count()).is_equal(state.lobby.players.size())


func test_characters_start_on_their_own_start_point() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	match_scene.setup(_create_match_state(RoleRules.Role.CITIZEN, LobbyState.DEFAULT_MAX_PLAYERS))
	add_child(match_scene)

	var start_points: Node2D = match_scene.get_node("TownMap/StartPoints")
	var players: Node2D = match_scene.get_node(PLAYERS_PATH)

	assert_int(start_points.get_child_count()).is_equal(LobbyState.DEFAULT_MAX_PLAYERS)
	assert_int(players.get_child_count()).is_equal(LobbyState.DEFAULT_MAX_PLAYERS)
	for index: int in range(players.get_child_count()):
		var character: Character = players.get_child(index)
		var start_point: Marker2D = start_points.get_child(index)
		assert_vector(character.global_position).is_equal(start_point.global_position)


func test_player_who_left_does_not_shift_other_start_points() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	var state := _create_match_state(RoleRules.Role.CITIZEN)
	state.lobby.players[1].connection_state = PlayerInfo.ConnectionState.OUT
	match_scene.setup(state)
	add_child(match_scene)

	var third_character: Character = match_scene.get_node("%s/player_2" % PLAYERS_PATH)
	var third_start_point: Marker2D = match_scene.get_node("TownMap/StartPoints/StartPoint3")

	assert_vector(third_character.global_position).is_equal(third_start_point.global_position)


func test_characters_share_y_sort_with_buildings() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	add_child(match_scene)

	var objects: Node2D = match_scene.get_node("TownMap/Objects")
	var players: Node2D = match_scene.get_node(PLAYERS_PATH)

	assert_bool(objects.y_sort_enabled).is_true()
	assert_bool(players.y_sort_enabled).is_true()


func test_local_camera_stops_at_map_edges() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	match_scene.setup(_create_match_state(RoleRules.Role.CITIZEN))
	add_child(match_scene)

	var camera: Camera2D = match_scene.get_node("%s/%s/Camera2D" % [PLAYERS_PATH, HOST_ID])

	assert_bool(camera.enabled).is_true()
	assert_int(camera.limit_left).is_equal(0)
	assert_int(camera.limit_top).is_equal(0)
	assert_int(camera.limit_right).is_equal(7040)
	assert_int(camera.limit_bottom).is_equal(3168)


func test_handover_sends_the_last_host_backup() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	add_child(match_scene)
	var host_backup: HostBackupSync = match_scene.get_node("%HostBackupSync")

	assert_bool(NetworkManager.handover_starting.is_connected(host_backup.flush_now)).is_true()

	remove_child(match_scene)
	assert_bool(NetworkManager.handover_starting.is_connected(host_backup.flush_now)).is_false()


func test_role_reveal_locks_local_controls_until_continue() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	match_scene.setup(_create_match_state(RoleRules.Role.CITIZEN))
	add_child(match_scene)

	var touch_control: CanvasLayer = match_scene.get_node("TouchControl")
	var local_character: Character = match_scene.get_node("%s/%s" % [PLAYERS_PATH, HOST_ID])
	var remote_character: Character = match_scene.get_node("%s/player_1" % PLAYERS_PATH)
	var emitted_positions: Array[Vector2] = []
	match_scene.character_position_changed.connect(
		func(pos: Vector2) -> void: emitted_positions.append(pos)
	)

	match_scene._physics_process(0.016)

	assert_bool(touch_control.visible).is_false()
	assert_bool(local_character.is_physics_processing()).is_false()
	assert_bool(remote_character.is_physics_processing()).is_true()
	assert_int(emitted_positions.size()).is_equal(0)

	var role_reveal: RoleReveal = match_scene.get_node("%RoleReveal")
	var continue_button: Button = role_reveal.get_node("%ContinueButton")
	continue_button.pressed.emit()
	assert_bool(touch_control.visible).is_false()
	await await_signal_on(role_reveal, "continue_requested", [], CONTINUE_TIMEOUT_MSEC)
	emitted_positions.clear()
	match_scene._physics_process(0.016)

	assert_bool(touch_control.visible).is_true()
	assert_bool(local_character.is_physics_processing()).is_true()
	assert_int(emitted_positions.size()).is_equal(1)


func test_continue_hides_role_reveal_and_refresh_roster_keeps_it_hidden() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	match_scene.setup(_create_match_state(RoleRules.Role.CITIZEN))
	add_child(match_scene)

	var role_reveal: RoleReveal = match_scene.get_node("%RoleReveal")
	var continue_button: Button = role_reveal.get_node("%ContinueButton")
	continue_button.pressed.emit()
	await await_signal_on(role_reveal, "continue_requested", [], CONTINUE_TIMEOUT_MSEC)

	assert_bool(role_reveal.visible).is_false()
	assert_bool(match_scene.is_inside_tree()).is_true()

	match_scene.refresh_roster()

	assert_bool(role_reveal.visible).is_false()


func test_meeting_call_covers_the_match_until_it_finishes() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	match_scene.setup(_create_match_state(RoleRules.Role.NONE))
	add_child(match_scene)
	var screen: MeetingCallScreen = match_scene.get_node("%MeetingCallScreen")
	var touch_control: CanvasLayer = match_scene.get_node("TouchControl")
	var hud: CanvasLayer = match_scene.get_node("HUD")
	var name_label: Label = screen.get_node("%CallerNameLabel")

	match_scene.show_meeting_call(HOST_ID, 0, [])

	assert_bool(screen.visible).is_true()
	assert_str(name_label.text).is_equal(HOST_NAME)
	assert_bool(touch_control.visible).is_false()
	assert_bool(hud.visible).is_false()

	screen._finish()

	assert_bool(touch_control.visible).is_true()
	assert_bool(hud.visible).is_true()


func test_setup_with_invalid_role_keeps_role_reveal_hidden() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate())
	var invalid_state := _create_match_state(RoleRules.Role.NONE)
	match_scene.setup(invalid_state)
	add_child(match_scene)

	var role_reveal: RoleReveal = match_scene.get_node("%RoleReveal")
	var players: Node2D = match_scene.get_node(PLAYERS_PATH)
	assert_bool(role_reveal.visible).is_false()

	match_scene.setup(_create_match_state(RoleRules.Role.CITIZEN))
	assert_bool(role_reveal.visible).is_true()

	match_scene.setup(_create_match_state(RoleRules.Role.NONE))
	assert_bool(role_reveal.visible).is_false()
	assert_int(players.get_child_count()).is_equal(invalid_state.lobby.players.size())


func _assert_hud_contains_no_role_text(root: Node) -> void:
	# The bar names both sides on every phone, so its words say nothing about this player.
	if root is BlueRedBar:
		return
	for child: Node in root.get_children():
		if child is Label:
			var label: Label = child
			assert_str(label.text).not_contains("Citizen")
			assert_str(label.text).not_contains("Peddler")
		_assert_hud_contains_no_role_text(child)


func _create_match_state(
	local_role: RoleRules.Role, player_count: int = LobbyState.DEFAULT_MIN_PLAYERS
) -> MatchState:
	var rng := RandomNumberGenerator.new()
	rng.seed = FIXED_SEED
	var lobby := LobbyRules.create_lobby(HOST_ID, HOST_NAME, rng)
	for index: int in range(1, player_count):
		LobbyRules.add_player(
			lobby,
			lobby.lobby_code,
			StringName(PLAYER_ID_FORMAT % index),
			PLAYER_NAME_FORMAT % index
		)
	lobby.status = LobbyState.Status.IN_MATCH
	return MatchState.new(lobby, HOST_ID, local_role)
