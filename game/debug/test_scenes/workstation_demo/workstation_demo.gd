## Runs one placeholder workstation end to end on one device, playing the host's part.
extends Node


const PlaceholderCheck := preload("res://debug/test_scenes/workstation_demo/placeholder_check.gd")
const PlaceholderWorkstation := preload(
	"res://debug/test_scenes/workstation_demo/placeholder_workstation.gd"
)
const WORKSTATION_ID: StringName = &"placeholder"
const PLAYER_ID: StringName = &"ben"

var _registry := CheckRegistry.new()
var _interference := InterferenceState.new()
var _check: WorkstationCheck = PlaceholderCheck.new(WORKSTATION_ID, true)
var _posts: Array[Post] = []
var _post_index: int = 0
var _workstation: Workstation
var _log_label := Label.new()


func _ready() -> void:
	_posts = [
		_make_post(&"post_1", "Jaro Updates", "VM Baronda", Post.Truth.TRUE),
		_make_post(&"post_2", "Tsismis Corner", "Councilor Santos", Post.Truth.FALSE),
		_make_post(&"post_3", "Kapitbahay", "", Post.Truth.UNSETTLED),
	]
	_workstation = PlaceholderWorkstation.new()
	_workstation.workstation_id = WORKSTATION_ID
	_workstation.position = Vector2(24, 24)
	add_child(_workstation)
	_workstation.check_requested.connect(_on_check_requested)
	_workstation.activity_finished.connect(_on_activity_finished)
	_workstation.check_cancelled.connect(_on_check_cancelled)
	_registry.post_closed.connect(_on_post_closed)

	var controls := VBoxContainer.new()
	controls.position = Vector2(420, 24)
	controls.custom_minimum_size.x = 360
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(controls)
	for entry: Array in [
		["Next post", _next_post],
		["Peddler interferes", _interfere],
		["Close post", func() -> void: _registry.close_post(_current_post().id)],
	]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(200, 48)
		button.pressed.connect(entry[1])
		controls.add_child(button)
	controls.add_child(_log_label)
	_write_log("Ready.")


func _on_check_requested(_p_workstation_id: StringName) -> void:
	var post := _current_post()
	if not _registry.start_check(PLAYER_ID, post.id):
		_write_log("%s is closed, so no new checks." % post.id)
		return
	var claim := '"%s"' % post.content if not post.content.is_empty() else "(says nothing about who)"
	_workstation.open_activity("%s: %s" % [post.author, claim])


func _on_activity_finished(_p_workstation_id: StringName, p_output: Dictionary) -> void:
	var post := _current_post()
	var result := _check.finish(PLAYER_ID, post, p_output, _registry, _interference, _now())
	if result == null:
		_write_log("No result: %s is not checking %s." % [PLAYER_ID, post.id])
		_workstation.close_activity()
		return
	_workstation.show_result(result)
	_write_log("Host only: interfered=%s details=%s" % [result.interfered, result.details])


func _on_check_cancelled(_p_workstation_id: StringName) -> void:
	_registry.end_check(PLAYER_ID)
	_workstation.close_activity()


func _on_post_closed(p_post_id: StringName, p_player_ids: Array[StringName]) -> void:
	_write_log("%s closed. Still checking it: %s" % [p_post_id, p_player_ids])


func _next_post() -> void:
	_post_index = (_post_index + 1) % _posts.size()
	_write_log("Now on %s." % _current_post().id)


func _interfere() -> void:
	_interference.interfere(WORKSTATION_ID, _now())
	_write_log("The Peddler interfered for %d s." % InterferenceState.DURATION_SECONDS)


func _current_post() -> Post:
	return _posts[_post_index]


func _write_log(p_line: String) -> void:
	_log_label.text = "Player %s · %s\n%s" % [PLAYER_ID, _current_post().id, p_line]


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _make_post(p_id: StringName, p_author: String, p_claim: String, p_truth: Post.Truth) -> Post:
	return Post.new(p_id, p_author, 0.0, p_claim, &"jaro_classes", Post.Slot.WHO, p_truth, 0)
