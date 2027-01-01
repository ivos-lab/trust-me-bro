class_name Main
extends Node

## Root scene controller coordinating menus, lobby, role reveal, and match lifecycle.

enum Screen {
	MAIN_MENU,
	PLAY_HUB,
	LOBBY,
	MATCH,
	MATCH_END,
}

const MATCH_SCENE := preload("res://gameplay/match/match.tscn")
const LOADING_SCENE := preload("res://ui/menus/loading_screen/loading_screen.tscn")
# Loaded only when the lobby opens, so its large art does not stay in memory during the match.
const LOBBY_SCENE_PATH := "res://gameplay/lobby/lobby_map.tscn"
# Optional debug-only resource loaded dynamically so game/debug/ can be excluded on export.
const DEV_SETTINGS_PATH := "res://debug/tools/dev_settings.tres"
const PROP_SKIP_PROFILE_SAVE := &"skip_profile_save"

var _dev_settings: Resource = null
var _profile: PlayerProfile = null
var _profile_path := ProfileStore.DEFAULT_PATH
var _match_state: MatchState = null
var _match_scene: Match = null
var _loading_screen: LoadingScreen = null
var _lobby_map: LobbyMap = null
var _pending_lobby_state: LobbyState = null
var _screen_transition_sequence := 0
var _screen_transition_tween: Tween

@onready var _ui_layer: CanvasLayer = $UILayer
@onready var _main_menu: MainMenu = $UILayer/MainMenu
@onready var _display_name_modal: DisplayNameModal = %DisplayNameModal
@onready var _play_hub: PlayHub = $UILayer/PlayHub
@onready var _lobby_screen: LobbyScreen = $UILayer/LobbyScreen
@onready var _match_end_screen: MatchEndScreen = %MatchEndScreen
@onready var _screen_cover: ColorRect = %ScreenCover


func _ready() -> void:
	_main_menu.local_requested.connect(_on_local_requested)
	_main_menu.display_name_changed.connect(_on_display_name_changed)
	_display_name_modal.display_name_submitted.connect(_on_display_name_modal_submitted)

	_play_hub.back_requested.connect(_on_play_hub_back)
	_play_hub.create_lobby_requested.connect(NetworkManager.create_lobby)
	_play_hub.join_lobby_requested.connect(NetworkManager.join_lobby)

	_lobby_screen.leave_requested.connect(NetworkManager.leave_lobby)
	_lobby_screen.start_match_requested.connect(NetworkManager.start_match)
	_lobby_screen.color_selected.connect(NetworkManager.select_color)
	_match_end_screen.return_to_menu_requested.connect(_on_match_end_return)

	NetworkManager.lobby_created.connect(_on_lobby_entered)
	NetworkManager.lobby_joined.connect(_on_lobby_entered)
	NetworkManager.lobby_updated.connect(_on_lobby_updated)
	NetworkManager.join_failed.connect(_on_join_failed)
	NetworkManager.match_started.connect(_on_match_started)
	NetworkManager.lobby_closed.connect(_on_lobby_closed)
	NetworkManager.match_ended.connect(_on_match_ended)
	NetworkManager.match_time_changed.connect(_on_match_time_changed)
	NetworkManager.meeting_called.connect(_on_meeting_called)

	_dev_settings = _load_dev_settings()
	_profile_path = (
		ProfileStore.resolve_profile_path() if OS.is_debug_build() else ProfileStore.DEFAULT_PATH
	)
	_profile = (
		PlayerProfile.new()
		if _should_skip_profile_save()
		else ProfileStore.load_profile(_profile_path)
	)
	var saved_check := LobbyRules.validate_display_name(_profile.display_name)
	_show_screen(Screen.MAIN_MENU)
	if saved_check.ok:
		_profile.display_name = saved_check.value
		NetworkManager.local_display_name = saved_check.value
		_main_menu.set_display_name(saved_check.value)
		_set_name_modal_open(false)
		_main_menu.play_entrance()
	else:
		_profile.display_name = ""
		_main_menu.set_display_name("")
		_main_menu.prepare_for_first_launch()
		_set_name_modal_open(true)


# TEMP: F9 simulates a dropped connection on desktop; remove after the real phone test.
func _unhandled_key_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if (
		OS.is_debug_build()
		and key_event != null
		and key_event.pressed
		and key_event.keycode == KEY_F9
	):
		NetworkManager.debug_drop_connection()


func _show_screen(screen: Screen) -> void:
	_cancel_screen_transition()
	_apply_screen(screen)


func _apply_screen(screen: Screen) -> void:
	_main_menu.visible = screen == Screen.MAIN_MENU
	_play_hub.visible = screen == Screen.PLAY_HUB
	_lobby_screen.visible = screen == Screen.LOBBY
	_match_end_screen.visible = screen == Screen.MATCH_END


func _transition_to_screen(on_covered: Callable) -> void:
	_cancel_screen_transition()
	_screen_transition_sequence += 1
	var sequence := _screen_transition_sequence
	_screen_transition_tween = UiMotion.change_screen(
		_screen_cover, _on_screen_transition_covered.bind(sequence, on_covered)
	)


func _on_screen_transition_covered(sequence: int, on_covered: Callable) -> void:
	if sequence != _screen_transition_sequence:
		return
	on_covered.call()


func _cancel_screen_transition() -> void:
	_screen_transition_sequence += 1
	_pending_lobby_state = null
	if _screen_transition_tween != null and _screen_transition_tween.is_valid():
		_screen_transition_tween.kill()
	_screen_cover.hide()
	_screen_cover.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	_screen_cover.offset_transform_scale = Vector2.ONE
	_screen_cover.offset_transform_rotation = 0.0


func _update_lobby_screen(state: LobbyState) -> void:
	_lobby_screen.update_lobby(state, NetworkManager.local_player_id)


func _set_name_modal_open(is_open: bool) -> void:
	_main_menu.set_interactable(not is_open)
	if is_open:
		_display_name_modal.open()
	else:
		_display_name_modal.close()


func _load_dev_settings() -> Resource:
	if not OS.is_debug_build() or not ResourceLoader.exists(DEV_SETTINGS_PATH):
		return null
	return load(DEV_SETTINGS_PATH)


func _should_skip_profile_save() -> bool:
	return _dev_settings != null and _dev_settings.get(PROP_SKIP_PROFILE_SAVE) == true


func _save_display_name(display_name: String) -> bool:
	_profile.display_name = display_name
	NetworkManager.local_display_name = display_name
	_main_menu.set_display_name(display_name)

	if _should_skip_profile_save():
		return true

	var err := ProfileStore.save_profile(_profile, _profile_path)
	if err != OK:
		push_warning("Failed to save display name (error %d)" % err)
		_main_menu.show_message("Name set for this session, but could not save to this device.")
		return false
	return true


# --- Loading Screen ---


# Covers whatever screen is showing until it closes, so it never changes the current screen.
func _open_loading_screen() -> void:
	_close_loading_screen()
	_loading_screen = LOADING_SCENE.instantiate()
	_loading_screen.next_scene = MATCH_SCENE.resource_path
	_loading_screen.change_scene_when_ready = false
	_loading_screen.scene_ready.connect(_on_loading_screen_scene_ready)
	_ui_layer.add_child(_loading_screen)


func _close_loading_screen() -> void:
	if _loading_screen != null:
		var old_loading := _loading_screen
		_loading_screen = null
		if old_loading.scene_ready.is_connected(_on_loading_screen_scene_ready):
			old_loading.scene_ready.disconnect(_on_loading_screen_scene_ready)
		if old_loading.get_parent() == _ui_layer:
			_ui_layer.remove_child(old_loading)
		old_loading.queue_free()


func _on_loading_screen_scene_ready(_scene: PackedScene) -> void:
	_close_loading_screen()
	if _match_scene != null:
		_match_scene.play_role_reveal()


# --- Menu Handlers ---


func _on_display_name_modal_submitted(display_name: String) -> void:
	_set_name_modal_open(false)
	_save_display_name(display_name)
	_main_menu.play_first_launch_welcome()


func _on_display_name_changed(display_name: String) -> void:
	_save_display_name(display_name)


func _on_local_requested(display_name: String) -> void:
	if _profile.display_name != display_name:
		_save_display_name(display_name)
	NetworkManager.local_display_name = display_name
	_play_hub.prepare()
	_show_screen(Screen.PLAY_HUB)
	_play_hub.play_entrance()
	_main_menu.clear_message()


func _on_play_hub_back() -> void:
	NetworkManager.leave_lobby()
	_main_menu.clear_message()
	_show_screen(Screen.MAIN_MENU)
	_main_menu.resume_idle()


# --- Network Handlers ---


func _on_lobby_entered(state: LobbyState) -> void:
	_update_lobby_screen(state)
	# A rejoin is accepted as a join, but the player belongs back in the running match.
	if state.status == LobbyState.Status.IN_MATCH and _match_state != null:
		_match_state.lobby = state
		if _match_scene != null:
			_match_scene.refresh_roster()
			_show_screen(Screen.MATCH)
		return
	if state != null and state.status == LobbyState.Status.LOBBY:
		if _play_hub.visible:
			_transition_to_screen(_finish_lobby_entry)
			_pending_lobby_state = state
			return
		_mount_lobby_map(state)
	_show_screen(Screen.LOBBY)


func _finish_lobby_entry() -> void:
	var lobby_state := _pending_lobby_state
	_pending_lobby_state = null
	if lobby_state != null:
		_mount_lobby_map(lobby_state)
	_apply_screen(Screen.LOBBY)


func _mount_lobby_map(state: LobbyState) -> void:
	_teardown_lobby_map()
	_lobby_map = (load(LOBBY_SCENE_PATH) as PackedScene).instantiate()
	_lobby_map.lobby_state = state
	_lobby_map.local_player_id = NetworkManager.local_player_id
	add_child(_lobby_map)
	_lobby_map.spawn_lobby_players()
	_lobby_map.character_position_changed.connect(NetworkManager.send_character_position)
	NetworkManager.character_moved.connect(_lobby_map.move_character)


func _on_lobby_updated(state: LobbyState) -> void:
	_update_lobby_screen(state)
	if _pending_lobby_state != null:
		_pending_lobby_state = state
	if _match_state != null:
		_match_state.lobby = state
		if _match_scene != null:
			_match_scene.refresh_roster()
	if _lobby_map == null:
		return
	_lobby_map.lobby_state = state
	_lobby_map.spawn_lobby_players()
	_lobby_map.remove_missing_players()


func _on_join_failed(message: String) -> void:
	if _play_hub.visible:
		_play_hub.show_error(message)
	else:
		_main_menu.show_message(message)


func _on_match_started(state: LobbyState, local_role: RoleRules.Role) -> void:
	_open_loading_screen()
	_teardown_match_scene()
	_teardown_lobby_map()
	_match_state = MatchState.new(state, NetworkManager.local_player_id, local_role)
	_match_scene = MATCH_SCENE.instantiate()
	_match_scene.leave_requested.connect(NetworkManager.leave_lobby)
	_match_scene.character_position_changed.connect(NetworkManager.send_character_position)
	_match_scene.debug_meeting_requested.connect(NetworkManager.toggle_debug_meeting)
	_match_scene.megaphone_requested.connect(NetworkManager.call_meeting)
	NetworkManager.character_moved.connect(_match_scene.move_character)
	_match_scene.setup(_match_state)
	add_child(_match_scene)
	_match_scene.set_match_time(
		NetworkManager.get_match_seconds_left(), NetworkManager.is_match_paused()
	)
	_show_screen(Screen.MATCH)


func _on_match_time_changed(seconds: int, paused: bool) -> void:
	if _match_scene != null:
		_match_scene.set_match_time(seconds, paused)


func _on_meeting_called(caller_id: StringName, fooled_count: int, fooled_places: Array) -> void:
	if _match_scene != null:
		_match_scene.show_meeting_call(caller_id, fooled_count, fooled_places)


func _on_match_ended(reason: StringName) -> void:
	# Transport owns closing the peer after flushing notify_match_ended to clients.
	_close_loading_screen()
	_teardown_match_scene()
	_match_state = null
	_match_end_screen.show_result(reason)
	_show_screen(Screen.MATCH_END)


func _on_match_end_return() -> void:
	_main_menu.clear_message()
	_show_screen(Screen.MAIN_MENU)
	_main_menu.resume_idle()


func _on_lobby_closed(reason: String) -> void:
	_close_loading_screen()
	_teardown_match_scene()
	_teardown_lobby_map()
	_match_state = null
	if reason.is_empty():
		_main_menu.clear_message()
	_show_screen(Screen.MAIN_MENU)
	_main_menu.resume_idle()
	if not reason.is_empty():
		_main_menu.show_message(reason)


func _teardown_match_scene() -> void:
	if _match_scene != null:
		var old_match := _match_scene
		_match_scene = null
		if NetworkManager.character_moved.is_connected(old_match.move_character):
			NetworkManager.character_moved.disconnect(old_match.move_character)
		if old_match.get_parent() == self:
			remove_child(old_match)
		old_match.queue_free()


func _teardown_lobby_map() -> void:
	if _lobby_map != null:
		_lobby_map.queue_free()
		_lobby_map = null
