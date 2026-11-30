class_name Main
extends Node

enum Screen {
	MAIN_MENU,
	PLAY_HUB,
	LOBBY,
	MATCH,
}

@onready var _main_menu: MainMenu = $UILayer/MainMenu
@onready var _play_hub: PlayHub = $UILayer/PlayHub
@onready var _lobby_screen: LobbyScreen = $UILayer/LobbyScreen
# shortcut: remove MatchPlaceholder once the real Match scene replaces it.
@onready var _match_placeholder: Control = $UILayer/MatchPlaceholder
@onready var _match_lobby_code_label: Label = $UILayer/MatchPlaceholder/Margin/RootBox/MatchLobbyCodeLabel
@onready var _match_player_grid: GridContainer = $UILayer/MatchPlaceholder/Margin/RootBox/MatchPlayerGrid
@onready var _match_leave_button: Button = $UILayer/MatchPlaceholder/Margin/RootBox/MatchLeaveButton


func _ready() -> void:
	_main_menu.set_display_name(NetworkManager.local_display_name)
	_main_menu.local_requested.connect(_on_local_requested)

	_play_hub.back_requested.connect(_on_play_hub_back)
	_play_hub.create_lobby_requested.connect(NetworkManager.create_lobby)
	_play_hub.join_lobby_requested.connect(_on_join_lobby_requested)

	_lobby_screen.leave_requested.connect(NetworkManager.leave_lobby)
	_lobby_screen.start_match_requested.connect(NetworkManager.start_match)
	_match_leave_button.pressed.connect(NetworkManager.leave_lobby)

	NetworkManager.lobby_created.connect(_on_lobby_entered)
	NetworkManager.lobby_joined.connect(_on_lobby_entered)
	NetworkManager.lobby_updated.connect(_on_lobby_updated)
	NetworkManager.join_failed.connect(_on_join_failed)
	NetworkManager.match_started.connect(_on_match_started)
	NetworkManager.lobby_closed.connect(_on_lobby_closed)

	_show_screen(Screen.MAIN_MENU)


func _show_screen(screen: Screen) -> void:
	_main_menu.visible = screen == Screen.MAIN_MENU
	_play_hub.visible = screen == Screen.PLAY_HUB
	_lobby_screen.visible = screen == Screen.LOBBY
	_match_placeholder.visible = screen == Screen.MATCH


func _update_lobby_screen(state: LobbyState) -> void:
	_lobby_screen.update_lobby(
		state,
		NetworkManager.local_player_id,
		NetworkManager.get_host_addresses()
	)


func _update_match_placeholder(state: LobbyState) -> void:
	if state == null:
		return

	_match_lobby_code_label.text = "Lobby Code: %s" % state.lobby_code
	for child: Node in _match_player_grid.get_children():
		_match_player_grid.remove_child(child)
		child.queue_free()

	for player: PlayerInfo in state.players:
		var seat: PanelContainer = PanelContainer.new()
		seat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seat.custom_minimum_size = Vector2(0.0, 72.0)

		var label: Label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 20)
		label.text = "%s%s" % [player.display_name, " (Host)" if player.is_host else ""]

		seat.add_child(label)
		_match_player_grid.add_child(seat)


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


func _on_join_lobby_requested(lobby_code: String, host_ip: String) -> void:
	NetworkManager.join_lobby(lobby_code, "", host_ip)


# --- Network Handlers ---

func _on_lobby_entered(state: LobbyState) -> void:
	_update_lobby_screen(state)
	_show_screen(Screen.LOBBY)


func _on_lobby_updated(state: LobbyState) -> void:
	_update_lobby_screen(state)
	if _match_placeholder.visible:
		_update_match_placeholder(state)


func _on_join_failed(_code: String, message: String) -> void:
	if _play_hub.visible:
		_play_hub.show_error(message)
	else:
		_main_menu.show_message(message)


func _on_match_started(state: LobbyState) -> void:
	_update_match_placeholder(state)
	_show_screen(Screen.MATCH)


func _on_lobby_closed(reason: String) -> void:
	_show_screen(Screen.MAIN_MENU)
	if not reason.is_empty():
		_main_menu.show_message(reason)
	else:
		_main_menu.clear_message()
