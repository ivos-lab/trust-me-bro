extends GdUnitTestSuite

const MATCH_SCENE := preload("res://gameplay/match/match.tscn")
const HOST_ID := &"host"
const HOST_NAME := "Host"
const PLAYER_ID_FORMAT := "player_%d"
const PLAYER_NAME_FORMAT := "Player %d"
const FIXED_SEED := 42


func test_role_reveal_overlay_sits_above_hud_and_starts_hidden() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate() as Match)
	add_child(match_scene)

	var hud := match_scene.get_node("HUD") as CanvasLayer
	var overlay := match_scene.get_node("RoleRevealOverlay") as CanvasLayer
	var role_reveal := match_scene.get_node("%RoleReveal") as RoleReveal

	assert_int(overlay.layer).is_greater(hud.layer)
	assert_bool(role_reveal.visible).is_false()


func test_setup_before_ready_shows_local_role_and_hides_role_from_hud() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate() as Match)
	var state := _create_match_state(RoleRules.Role.PEDDLER)
	match_scene.setup(state)
	add_child(match_scene)

	var role_reveal := match_scene.get_node("%RoleReveal") as RoleReveal
	var title_label := role_reveal.get_node(
		"Margin/Center/Card/CardPadding/CardBox/RoleTitleLabel"
	) as Label

	assert_bool(role_reveal.visible).is_true()
	assert_str(title_label.text).is_equal("Peddler")
	_assert_hud_contains_no_role_text(match_scene.get_node("HUD"))


func test_setup_after_ready_shows_local_role() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate() as Match)
	add_child(match_scene)
	match_scene.setup(_create_match_state(RoleRules.Role.CITIZEN))

	var role_reveal := match_scene.get_node("%RoleReveal") as RoleReveal
	var title_label := role_reveal.get_node(
		"Margin/Center/Card/CardPadding/CardBox/RoleTitleLabel"
	) as Label

	assert_bool(role_reveal.visible).is_true()
	assert_str(title_label.text).is_equal("Citizen")


func test_continue_hides_role_reveal_and_refresh_roster_keeps_it_hidden() -> void:
	var match_scene: Match = auto_free(MATCH_SCENE.instantiate() as Match)
	match_scene.setup(_create_match_state(RoleRules.Role.CITIZEN))
	add_child(match_scene)

	var role_reveal := match_scene.get_node("%RoleReveal") as RoleReveal
	var continue_button := role_reveal.get_node(
		"Margin/Center/Card/CardPadding/CardBox/ContinueButton"
	) as Button
	continue_button.pressed.emit()

	assert_bool(role_reveal.visible).is_false()
	assert_bool(match_scene.is_inside_tree()).is_true()

	match_scene.refresh_roster()

	assert_bool(role_reveal.visible).is_false()


func _assert_hud_contains_no_role_text(root: Node) -> void:
	for child: Node in root.get_children():
		if child is Label:
			var label := child as Label
			assert_str(label.text).not_contains("Citizen")
			assert_str(label.text).not_contains("Peddler")
		_assert_hud_contains_no_role_text(child)


func _create_match_state(local_role: RoleRules.Role) -> MatchState:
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
	return MatchState.new(lobby, HOST_ID, local_role)
