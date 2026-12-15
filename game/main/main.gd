class_name Main
extends Node

enum Screen {
	MAIN_MENU,
	PLAY_HUB,
	LOBBY,
	ROLE_REVEAL,
	MATCH,
}

const MATCH_SCENE := preload("res://gameplay/match/match.tscn")

var _match_state: MatchState = null
var _match_scene: Match = null

@onready var _main_menu: MainMenu = $UILayer/MainMenu
@onready var _play_hub: PlayHub = $UILayer/PlayHub
@onready var _lobby_screen: LobbyScreen = $UILayer/LobbyScreen
@onready var _role_reveal: RoleReveal = $UILayer/RoleReveal


func _ready() -> void:
	_main_menu.set_display_name(NetworkManager.local_display_name)
	_main_menu.local_requested.connect(_on_local_requested)

	_play_hub.back_requested.connect(_on_play_hub_back)
	_play_hub.create_lobby_requested.connect(NetworkManager.create_lobby)
	_play_hub.join_lobby_requested.connect(NetworkManager.join_lobby)

	_lobby_screen.leave_requested.connect(NetworkManager.leave_lobby)
	_lobby_screen.start_match_requested.connect(NetworkManager.start_match)
	_lobby_screen.color_selected.connect(NetworkManager.select_color)
	_role_reveal.continue_requested.connect(_on_role_reveal_continue)

	NetworkManager.lobby_created.connect(_on_lobby_entered)
	NetworkManager.lobby_joined.connect(_on_lobby_entered)
	NetworkManager.lobby_updated.connect(_on_lobby_updated)
	NetworkManager.join_failed.connect(_on_join_failed)
	NetworkManager.match_started.connect(_on_match_started)
	NetworkManager.match_ended.connect(_on_match_ended)
	NetworkManager.lobby_closed.connect(_on_lobby_closed)

	_show_screen(Screen.MAIN_MENU)


func _show_screen(screen: Screen) -> void:
	_main_menu.visible = screen == Screen.MAIN_MENU
	_play_hub.visible = screen == Screen.PLAY_HUB
	_lobby_screen.visible = screen == Screen.LOBBY
	_role_reveal.visible = screen == Screen.ROLE_REVEAL


func _update_lobby_screen(state: LobbyState) -> void:
	_lobby_screen.update_lobby(
		state,
		NetworkManager.local_player_id,
		NetworkManager.get_host_addresses(),
		NetworkManager.get_host_notice()
	)


# --- Menu Handlers ---

func _on_local_requested(display_name: String) -> void:
	NetworkManager.local_display_name = display_name
	var supports_lan_ip: bool = not NetworkManager.get_host_addresses().is_empty()
	_play_hub.prepare(display_name, supports_lan_ip)
	_show_screen(Screen.PLAY_HUB)


func _on_play_hub_back() -> void:
	NetworkManager.leave_lobby()
	_main_menu.clear_message()
	_show_screen(Screen.MAIN_MENU)


# --- Network Handlers ---

func _on_lobby_entered(state: LobbyState) -> void:
	_update_lobby_screen(state)
	_show_screen(Screen.LOBBY)


func _on_lobby_updated(state: LobbyState) -> void:
	_update_lobby_screen(state)
	if _match_state != null:
		_match_state.lobby = state
		if _match_scene != null:
			_match_scene.refresh_roster()


func _on_join_failed(code: StringName, message: String) -> void:
	if _play_hub.visible:
		var reveal_host_ip: bool = code == LobbyRules.ERR_LOBBY_NOT_FOUND
		_play_hub.show_error(message, reveal_host_ip)
	else:
		_main_menu.show_message(message)


func _on_match_started(state: LobbyState, local_role: RoleRules.Role) -> void:
	_teardown_match_scene()
	_match_state = MatchState.new(state, NetworkManager.local_player_id, local_role)
	_match_state.timer = NetworkManager.get_match_timer()
	_role_reveal.show_role(local_role)
	_show_screen(Screen.ROLE_REVEAL)


func _on_role_reveal_continue() -> void:
	if _match_state == null:
		return
	NetworkManager.report_reveal_done()
	_teardown_match_scene()
	_match_scene = MATCH_SCENE.instantiate()
	_match_scene.leave_requested.connect(NetworkManager.leave_lobby)
	_match_scene.debug_meeting_requested.connect(NetworkManager.toggle_debug_meeting)
	_match_scene.setup(_match_state)
	add_child(_match_scene)
	_show_screen(Screen.MATCH)


# TEMP: log-only stub for the match end; replace with IV-83 [S-20] Win on time-up.
func _on_match_ended(reason: StringName) -> void:
	if OS.is_debug_build():
		print("Match ended: %s" % reason)


func _on_lobby_closed(reason: String) -> void:
	_teardown_match_scene()
	_match_state = null
	_show_screen(Screen.MAIN_MENU)
	if not reason.is_empty():
		_main_menu.show_message(reason)
	else:
		_main_menu.clear_message()


func _teardown_match_scene() -> void:
	if _match_scene != null:
		_match_scene.queue_free()
		_match_scene = null
