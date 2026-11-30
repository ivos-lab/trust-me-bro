## Runs one placeholder workstation end to end on one device, playing the host's part
## and displaying per-class logs for every step of the framework flow.
extends Node


const PlaceholderCheck := preload("res://debug/test_scenes/workstation_demo/placeholder_check.gd")
const PlaceholderWorkstation := preload(
	"res://debug/test_scenes/workstation_demo/placeholder_workstation.gd"
)
const WORKSTATION_ID: StringName = &"placeholder"
const PLAYER_ID: StringName = &"ben"
const CLASS_COLORS: Dictionary = {
	"Post": "#93c5fd",
	"Workstation": "#86efac",
	"CheckRegistry": "#fcd34d",
	"WorkstationCheck": "#c4b5fd",
	"InterferenceState": "#fca5a5",
	"WorkstationResult": "#67e8f9",
}

var _registry := CheckRegistry.new()
var _interference := InterferenceState.new()
var _check: PlaceholderCheck = PlaceholderCheck.new(WORKSTATION_ID, true)
var _posts: Array[Post] = []
var _post_index: int = 0
var _workstation: PlaceholderWorkstation
var _post_info_label: Label
var _log_view: RichTextLabel


func _ready() -> void:
	_posts = [
		_make_post(&"post_1", "Jaro Updates", "VM Baronda", Post.Truth.TRUE),
		_make_post(&"post_2", "Tsismis Corner", "Councilor Santos", Post.Truth.FALSE),
		_make_post(&"post_3", "Kapitbahay", "", Post.Truth.UNSETTLED),
	]
	_check.set_logger(_log_class)

	_workstation = PlaceholderWorkstation.new()
	_workstation.workstation_id = WORKSTATION_ID
	_workstation.position = Vector2(20, 20)
	_workstation.set_logger(_log_class)
	add_child(_workstation)
	_workstation.check_requested.connect(_on_check_requested)
	_workstation.activity_finished.connect(_on_activity_finished)
	_workstation.check_cancelled.connect(_on_check_cancelled)
	_registry.post_closed.connect(_on_post_closed)

	_build_controls_panel()
	_build_log_panel()
	_refresh_post_info()
	_log_current_post()


func _build_controls_panel() -> void:
	var controls := VBoxContainer.new()
	controls.position = Vector2(384, 20)
	controls.custom_minimum_size.x = 260
	controls.add_theme_constant_override("separation", 10)
	add_child(controls)

	var header := Label.new()
	header.text = "Host / Debug Controls"
	header.add_theme_font_size_override("font_size", 18)
	controls.add_child(header)

	_post_info_label = Label.new()
	_post_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(_post_info_label)

	for entry: Array in [
		["Next post", _next_post],
		["Peddler interferes", _interfere],
		["Close post", _close_current_post],
		["Test short hold (0.2 s)", _test_short_hold],
		["Clear log", _clear_log],
	]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(240, 48)
		button.pressed.connect(entry[1])
		controls.add_child(button)


func _build_log_panel() -> void:
	var panel_box := VBoxContainer.new()
	panel_box.position = Vector2(668, 20)
	panel_box.custom_minimum_size = Vector2(464, 608)
	panel_box.add_theme_constant_override("separation", 8)
	add_child(panel_box)

	var header := Label.new()
	header.text = "Per-Class Logs"
	header.add_theme_font_size_override("font_size", 18)
	panel_box.add_child(header)

	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.custom_minimum_size = Vector2(464, 564)
	panel_box.add_child(frame)

	_log_view = RichTextLabel.new()
	_log_view.bbcode_enabled = true
	_log_view.scroll_following = true
	_log_view.selection_enabled = true
	_log_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(_log_view)


func _on_check_requested(_p_workstation_id: StringName) -> void:
	var post := _current_post()
	var started: bool = _registry.start_check(PLAYER_ID, post.id)
	var checkers: Array[StringName] = _registry.get_player_ids_checking(post.id)
	_log_class(
		"CheckRegistry",
		"start_check(%s, %s) -> %s (checking=%s)" % [PLAYER_ID, post.id, started, checkers]
	)
	if not started:
		return
	var claim := '"%s"' % post.content if not post.content.is_empty() else "(says nothing about who)"
	_workstation.open_activity("%s: %s" % [post.author, claim])


func _on_activity_finished(_p_workstation_id: StringName, p_output: Dictionary) -> void:
	var post := _current_post()
	var now: float = _now()
	var active_post_id: StringName = _registry.get_post_id_checked_by(PLAYER_ID)
	_log_class(
		"CheckRegistry",
		"get_post_id_checked_by(%s) -> %s (is_post_closed=%s)"
		% [PLAYER_ID, active_post_id, _registry.is_post_closed(post.id)]
	)
	var interfered_now: bool = _interference.is_interfered(WORKSTATION_ID, now)
	_log_class(
		"InterferenceState",
		"is_interfered(&\"%s\", %.2fs) -> %s" % [WORKSTATION_ID, now, interfered_now]
	)
	_log_class(
		"WorkstationCheck",
		"finish(player=%s, post=%s, output=%s, now=%.2fs)" % [PLAYER_ID, post.id, p_output, now]
	)
	var result := _check.finish(PLAYER_ID, post, p_output, _registry, _interference, now)
	if result == null:
		_log_class("WorkstationCheck", "finish() -> null (check ignored or rejected)")
		_workstation.close_activity()
		return
	if result.interfered:
		_log_class("InterferenceState", "apply_to() swapped color and replaced summary")
	var color_name: String = WorkstationResult.ResultType.keys()[result.color]
	_log_class(
		"WorkstationResult",
		'player-visible: color=%s, source="%s", post_closed=%s'
		% [color_name, result.source_label, result.post_closed]
	)
	_log_class(
		"WorkstationResult",
		"host-only: interfered=%s, details=%s" % [result.interfered, result.details]
	)
	_workstation.show_result(result)


func _on_check_cancelled(_p_workstation_id: StringName) -> void:
	_registry.end_check(PLAYER_ID)
	_log_class("CheckRegistry", "end_check(%s)" % PLAYER_ID)
	_workstation.close_activity()


func _on_post_closed(p_post_id: StringName, p_player_ids: Array[StringName]) -> void:
	_log_class(
		"CheckRegistry",
		"signal post_closed(post_id=%s, player_ids=%s)" % [p_post_id, p_player_ids]
	)


func _next_post() -> void:
	_post_index = (_post_index + 1) % _posts.size()
	_refresh_post_info()
	_log_current_post()


func _interfere() -> void:
	var now: float = _now()
	_interference.interfere(WORKSTATION_ID, now)
	_log_class(
		"InterferenceState",
		'interfere(&"%s", %.2fs) -> active until %.2fs'
		% [WORKSTATION_ID, now, now + InterferenceState.DURATION_SECONDS]
	)


func _close_current_post() -> void:
	var post := _current_post()
	_log_class("CheckRegistry", "close_post(%s)" % post.id)
	_registry.close_post(post.id)
	_refresh_post_info()


func _test_short_hold() -> void:
	_log_class("Workstation", 'simulated short output -> finish_activity({"held_seconds": 0.2})')
	_on_activity_finished(WORKSTATION_ID, {"held_seconds": 0.2})


func _clear_log() -> void:
	_log_view.clear()


func _refresh_post_info() -> void:
	var post := _current_post()
	var slot_name: String = Post.Slot.keys()[post.situation_slot]
	var truth_name: String = Post.Truth.keys()[post.truth]
	var status: String = "CLOSED" if _registry.is_post_closed(post.id) else "OPEN"
	var claim: String = '"%s"' % post.content if not post.content.is_empty() else "(empty)"
	_post_info_label.text = (
		"Player: %s\nPost: %s (%s)\nAuthor: %s\nSlot: %s · Claim: %s\nHost truth: %s"
		% [PLAYER_ID, post.id, status, post.author, slot_name, claim, truth_name]
	)


func _log_current_post() -> void:
	var post := _current_post()
	var slot_name: String = Post.Slot.keys()[post.situation_slot]
	var truth_name: String = Post.Truth.keys()[post.truth]
	_log_class(
		"Post",
		'selected %s · author="%s" · slot=%s · content="%s" · truth=%s (host)'
		% [post.id, post.author, slot_name, post.content, truth_name]
	)


func _log_class(p_class_name: String, p_message: String) -> void:
	var timestamp: float = _now()
	var color_hex: String = CLASS_COLORS.get(p_class_name, "#e5e7eb")
	var safe_message: String = p_message.replace("[", "[lb]")
	_log_view.append_text(
		"[color=#9ca3af]%5.2fs[/color] [b][color=%s][%s][/color][/b] %s\n"
		% [timestamp, color_hex, p_class_name, safe_message]
	)
	print("[%5.2fs] [%s] %s" % [timestamp, p_class_name, p_message])


func _current_post() -> Post:
	return _posts[_post_index]


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _make_post(p_id: StringName, p_author: String, p_claim: String, p_truth: Post.Truth) -> Post:
	return Post.new(p_id, p_author, 0.0, p_claim, &"jaro_classes", Post.Slot.WHO, p_truth, 0)
