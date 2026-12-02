extends Node

## Runs the sample workstations over LAN between several game windows on one computer.
##
## One window hosts a lobby; the others join it by code at 127.0.0.1. Workstations turn on
## as soon as a window is in the lobby, without starting a match, because a match needs at
## least four players. Only the host builds WorkstationState and shows factuality; the other
## windows only register their workstations with WorkstationSync.

const SITUATION_PATH := "res://data/situations/resources/lunaria_outbreak.tres"
const LOCAL_HOST_IP := "127.0.0.1"
# How often the host redraws who is checking what.
const HOST_REFRESH_SEC := 0.25

var _state: WorkstationState  # Host only.
var _posts: Array[PostResource] = []
var _post_index := 0
var _match_started_msec := 0
var _display_name_by_player_id: Dictionary[StringName, String] = {}
var _is_host := false
var _refresh_elapsed := 0.0

var _status_label: Label
var _code_edit: LineEdit
var _host_button: Button
var _join_button: Button

@onready var _sync: WorkstationSync = $WorkstationSync
@onready var _sample_workstation: SampleWorkstation = $SampleWorkstation
@onready var _drag_workstation: SampleDragWorkstation = $SampleDragWorkstation
@onready var _debug_panel: WorkstationDebugPanel = $DebugPanel


func _ready() -> void:
	_posts = _load_sample_posts()
	_build_lobby_bar()
	for workstation: Workstation in _get_workstations():
		_sync.register_workstation(workstation)
		workstation.check_requested.connect(_on_check_requested)
		workstation.activity_finished.connect(_on_activity_finished)
		workstation.check_cancelled.connect(_on_check_cancelled)
		workstation.visible = false
	_select_current_post()

	NetworkManager.lobby_created.connect(_on_lobby_created)
	NetworkManager.lobby_joined.connect(_on_lobby_joined)
	NetworkManager.lobby_updated.connect(_on_lobby_updated)
	NetworkManager.join_failed.connect(_on_join_failed)
	NetworkManager.lobby_closed.connect(_on_lobby_closed)
	_debug_panel.next_post_pressed.connect(_on_next_post_pressed)
	_debug_panel.close_post_pressed.connect(_on_close_post_pressed)

	_set_window_title("not connected")
	_refresh_debug_info()


func _process(p_delta: float) -> void:
	if not _is_host:
		return
	_refresh_elapsed += p_delta
	if _refresh_elapsed >= HOST_REFRESH_SEC:
		_refresh_elapsed = 0.0
		_refresh_debug_info()


func _exit_tree() -> void:
	NetworkManager.leave_lobby()


# --- Lobby ---

func _on_host_pressed() -> void:
	_status_label.text = "Starting a lobby..."
	NetworkManager.create_lobby()


func _on_join_pressed() -> void:
	_status_label.text = "Joining %s..." % _code_edit.text
	NetworkManager.join_lobby(_code_edit.text.strip_edges().to_upper(), LOCAL_HOST_IP)


func _on_lobby_created(p_state: LobbyState) -> void:
	_is_host = true
	_match_started_msec = Time.get_ticks_msec()
	var checks: Array[WorkstationCheck] = []
	for workstation: Workstation in _get_workstations():
		checks.append(SampleCheck.new(workstation.workstation_id))
	_state = WorkstationState.new(checks, _posts)
	_state.post_closed.connect(_on_post_closed)
	_sync.setup_host(_state, _get_match_time)
	_enter_lobby(p_state, "HOST")


func _on_lobby_joined(p_state: LobbyState) -> void:
	_enter_lobby(p_state, "PLAYER")


func _on_lobby_updated(p_state: LobbyState) -> void:
	_remember_players(p_state)
	_debug_panel.append_log("Lobby", "%d players: %s" % [
		p_state.players.size(), ", ".join(_display_name_by_player_id.values())
	])


func _on_join_failed(p_code: StringName, p_message: String) -> void:
	_status_label.text = "Join failed (%s): %s" % [p_code, p_message]


func _on_lobby_closed(p_reason: String) -> void:
	_is_host = false
	_state = null
	for workstation: Workstation in _get_workstations():
		workstation.close_activity()
		workstation.visible = false
	_set_lobby_buttons_enabled(true)
	_status_label.text = "Lobby closed. %s" % p_reason
	_set_window_title("not connected")


func _enter_lobby(p_state: LobbyState, p_role: String) -> void:
	_remember_players(p_state)
	for workstation: Workstation in _get_workstations():
		workstation.visible = true
	_set_lobby_buttons_enabled(false)
	var me := _get_display_name(StringName(NetworkManager.local_player_id))
	_status_label.text = "%s · code %s · %s" % [p_role, p_state.lobby_code, me]
	_code_edit.text = p_state.lobby_code
	_set_window_title("%s %s · %s" % [p_role, p_state.lobby_code, me])
	_debug_panel.append_log("Lobby", "%s in lobby %s as %s" % [p_role, p_state.lobby_code, me])
	_refresh_debug_info()


func _remember_players(p_state: LobbyState) -> void:
	_display_name_by_player_id.clear()
	for player: PlayerInfo in p_state.players:
		_display_name_by_player_id[StringName(player.id)] = player.display_name


# --- Workstation signals (logged after WorkstationSync sent the request) ---

func _on_check_requested(p_workstation_id: StringName, p_post_id: StringName) -> void:
	_debug_panel.append_log(
		"Workstation", 'check_requested(&"%s", &"%s") -> host' % [p_workstation_id, p_post_id]
	)


func _on_activity_finished(p_workstation_id: StringName) -> void:
	_debug_panel.append_log("Workstation", 'activity_finished(&"%s") -> host' % p_workstation_id)


func _on_check_cancelled(p_workstation_id: StringName) -> void:
	_debug_panel.append_log("Workstation", 'check_cancelled(&"%s") -> host' % p_workstation_id)


func _on_post_closed(p_post_id: StringName, p_player_ids: Array[StringName]) -> void:
	_debug_panel.append_log(
		"WorkstationState", "post_closed(%s), was checking: %s" % [p_post_id, p_player_ids]
	)


# --- Debug panel ---

func _on_next_post_pressed() -> void:
	_post_index = (_post_index + 1) % _posts.size()
	_select_current_post()
	_refresh_debug_info()


func _on_close_post_pressed() -> void:
	if not _is_host:
		_debug_panel.append_log("Lobby", "Only the host can close a post.")
		return
	_state.close_post(_current_post().id)
	_refresh_debug_info()


func _refresh_debug_info() -> void:
	var post := _current_post()
	var post_text := 'Selected post: %s\n%s: "%s"' % [post.id, post.source, post.text]
	if not _is_host:
		_debug_panel.update_info(post_text, "Only the host sees factuality and active checks.")
		return

	var status := "CLOSED" if post.is_closed else "OPEN"
	var factuality_name: String = PostResource.Factuality.keys()[post.factuality]
	post_text += "\nHost factuality: %s · %s" % [factuality_name, status]
	var lines: Array[String] = ["Active checks (host):"]
	for player_id: StringName in _display_name_by_player_id:
		var post_id := _state.get_post_id_checked_by(player_id)
		var active := "none" if post_id == &"" else "%s @ %s" % [
			post_id, _state.get_workstation_id_used_by(player_id)
		]
		lines.append("  %s: %s" % [_display_name_by_player_id[player_id], active])
	_debug_panel.update_info(post_text, "\n".join(lines))


# --- Helpers ---

func _build_lobby_bar() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	# Bottom-left strip, kept left of the debug panel (x 776 and up) and below the workstations.
	var column := VBoxContainer.new()
	column.anchor_top = 1.0
	column.anchor_bottom = 1.0
	column.offset_left = 16.0
	column.offset_top = -100.0
	column.offset_right = 760.0
	column.offset_bottom = -16.0
	column.alignment = BoxContainer.ALIGNMENT_END
	layer.add_child(column)

	_status_label = Label.new()
	_status_label.text = "Host in one window, then join from the others with the code."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status_label)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	column.add_child(bar)

	_host_button = Button.new()
	_host_button.text = "Host lobby"
	_host_button.pressed.connect(_on_host_pressed)
	bar.add_child(_host_button)

	_code_edit = LineEdit.new()
	_code_edit.placeholder_text = "Code"
	_code_edit.custom_minimum_size = Vector2(110, 0)
	bar.add_child(_code_edit)

	_join_button = Button.new()
	_join_button.text = "Join at 127.0.0.1"
	_join_button.pressed.connect(_on_join_pressed)
	bar.add_child(_join_button)


func _set_lobby_buttons_enabled(p_enabled: bool) -> void:
	_host_button.disabled = not p_enabled
	_join_button.disabled = not p_enabled
	_code_edit.editable = p_enabled


func _get_workstations() -> Array[Workstation]:
	return [_sample_workstation, _drag_workstation]


func _get_display_name(p_player_id: StringName) -> String:
	return _display_name_by_player_id.get(p_player_id, String(p_player_id))


func _set_window_title(p_text: String) -> void:
	DisplayServer.window_set_title("Workstation LAN demo · %s" % p_text)


## Every window loads the same posts in the same order, so post ids match across windows.
func _load_sample_posts() -> Array[PostResource]:
	var situation := (load(SITUATION_PATH) as SituationResource).duplicate(true) as SituationResource
	var picked: Array[PostResource] = []
	var wanted_factualities: Array[PostResource.Factuality] = [
		PostResource.Factuality.TRUE,
		PostResource.Factuality.FALSE,
		PostResource.Factuality.LACKS_EVIDENCE,
	]
	for factuality: PostResource.Factuality in wanted_factualities:
		for candidate: PostResource in situation.posts:
			if candidate.factuality == factuality:
				candidate.id = StringName("post_%d" % (picked.size() + 1))
				picked.append(candidate)
				break
	return picked


func _current_post() -> PostResource:
	return _posts[_post_index]


func _get_match_time() -> float:
	return (Time.get_ticks_msec() - _match_started_msec) / 1000.0


## Stands in for the feed: every workstation's Check button asks for the selected post.
func _select_current_post() -> void:
	var post_id := _current_post().id
	_sample_workstation.selected_post_id = post_id
	_drag_workstation.selected_post_id = post_id
