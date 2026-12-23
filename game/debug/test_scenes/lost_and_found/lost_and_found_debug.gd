class_name LostAndFoundDebug
extends Node2D

## Plays the whole workstation flow on one device, with mock posts and records.
##
## This device is the host and one player, Ana. The debug panel stands in for the systems that
## don't exist yet: other players, planting, power boxes, meetings, and scoring.

const PLAYER_ID := &"player_ana"
const OTHER_PLAYER_ID := &"player_ben"
const POWER_BOX_ID := &"box_a"
const LOG_LINES_MAX := 9

@export var situation: SituationResource
@export var workstation_resource: WorkstationResource
@export var genuine_records: Array[LostAndFoundRecordResource]
@export var planted_fake_records: Array[LostAndFoundRecordResource]

var _state: WorkstationState
var _role := RoleRules.Role.CITIZEN
var _is_voted_out := false
var _is_meeting_active := false
var _log_lines: Array[String] = []

@onready var _sync: WorkstationSync = %WorkstationSync
@onready var _stations: Array[LostAndFound] = [%LostAndFoundEast, %LostAndFoundWest]
@onready var _panel: Control = %DebugPanel
@onready var _panel_button: Button = %PanelButton
@onready var _role_button: Button = %RoleButton
@onready var _voted_out_button: Button = %VotedOutButton
@onready var _power_button: Button = %PowerButton
@onready var _meeting_button: Button = %MeetingButton
@onready var _host_label: Label = %HostLabel
@onready var _log_label: Label = %LogLabel


func _ready() -> void:
	for station: LostAndFound in _stations:
		_sync.register_workstation(station)
		_sync.power_changed.connect(station.show_power)
		station.check_requested.connect(_on_check_requested)
		station.activity_finished.connect(_on_activity_finished)
		station.check_cancelled.connect(_on_check_cancelled)
	_sync.verdict_accepted.connect(_on_verdict_accepted)
	_sync.record_torn.connect(_on_record_torn)
	_sync.power_changed.connect(_on_power_changed)
	_panel_button.pressed.connect(_on_panel_pressed)
	_role_button.pressed.connect(_on_role_pressed)
	_voted_out_button.pressed.connect(_on_voted_out_pressed)
	_power_button.pressed.connect(_on_power_pressed)
	_meeting_button.pressed.connect(_on_meeting_pressed)
	%PlantButton.pressed.connect(_on_plant_pressed)
	%OtherTearButton.pressed.connect(_on_other_tear_pressed)
	%DropButton.pressed.connect(_on_drop_pressed)
	%ResetButton.pressed.connect(_on_reset_pressed)
	_panel.visible = false
	_start_match()


func _process(_delta: float) -> void:
	if _panel.visible:
		_host_label.text = _describe_host_state()


# --- Match setup ---


func _start_match() -> void:
	_state = WorkstationState.new([], situation.posts)
	var safe_posts: Dictionary[StringName, Dictionary] = {}
	var options: Array[PostOption] = []
	for post: PostResource in situation.posts:
		safe_posts[post.id] = SituationLoader.to_safe_post(post)
		# The second post stands in for a saved one, to show that saved posts come first.
		options.append(
			PostOption.new(post.id, _state.get_post_label(post.id), post == situation.posts[1])
		)
	for station: LostAndFound in _stations:
		_state.register_workstation(station.physical_id, workstation_resource)
		station.set_posts(safe_posts)
		station.set_post_options(options)
	_sync.setup_host(
		_state,
		func(_player_id: StringName) -> RoleRules.Role: return _role,
		func(_player_id: StringName) -> bool: return _is_voted_out,
		[POWER_BOX_ID],
		_find_records,
		func(_peer_id: int) -> StringName: return PLAYER_ID
	)


# TEMP: looks through the exported records; replace with SituationResource.get_records() once
# IV-198 merges.
func _find_records(
	workstation_id: StringName, post: PostResource
) -> Array[WorkstationRecordResource]:
	var matches: Array[WorkstationRecordResource] = []
	for record: LostAndFoundRecordResource in genuine_records:
		if record.workstation_id == workstation_id and record.is_about(post):
			matches.append(record)
	return matches


# --- Stand-ins for systems that don't exist yet ---


# The verdict system (IV-87) will score this and give the card.
func _on_verdict_accepted(
	player_id: StringName,
	_workstation_id: StringName,
	post: PostResource,
	verdict: VerdictState.Verdict
) -> void:
	var is_correct := verdict == _get_correct_verdict(post)
	var message := "Not quite. The post is still closed for you."
	if _is_voted_out:
		message = "Answer sent. You're voted out, so it doesn't score."
	elif is_correct and verdict == VerdictState.Verdict.UNDECIDED:
		message = "Correct! There isn't enough evidence to know."
	elif is_correct:
		message = "Correct! You earned a Check Card."
	_get_open_station().show_verdict_feedback(verdict, message)
	_log("%s gave a verdict: %s" % [player_id, VerdictState.Verdict.find_key(verdict)])


# The tear system (IV-207) will spend tears and give the Trace Card.
func _on_record_torn(
	player_id: StringName, _workstation_id: StringName, _post: PostResource, was_fake: bool
) -> void:
	_get_open_station().show_tear_feedback(
		(
			"It was fake! You earned a Trace Card."
			if was_fake
			else "It was genuine. It comes back after the next meeting."
		)
	)
	_log("%s tore a %s record" % [player_id, "fake" if was_fake else "genuine"])


# The planting request (IV-100) will replace this. Planting covers every post that has a fake.
func _on_plant_pressed() -> void:
	if not WorkstationRules.can_plant(_state, RoleRules.Role.PEDDLER, false):
		_log("Refused: no planting during a brownout")
		return

	var planted_count := 0
	for fake: LostAndFoundRecordResource in planted_fake_records:
		for post_id: StringName in fake.related_post_ids:
			if _state.get_record_state().plant_fake(fake.workstation_id, post_id, fake):
				planted_count += 1
	_log("Peddler planted fake records for %d posts" % planted_count)


## Ben opens the record Ana is viewing and tears it.
func _on_other_tear_pressed() -> void:
	var viewed := _state.get_investigation(PLAYER_ID)
	if viewed == null or viewed.record == null:
		_log("Open a record first, so Ben can tear it")
		return

	_state.start_investigation(OTHER_PLAYER_ID, viewed.workstation_id, viewed.post)
	_state.complete_minigame(OTHER_PLAYER_ID, viewed.record)
	WorkstationRules.tear_record(_state, OTHER_PLAYER_ID, RoleRules.Role.CITIZEN, false)
	_state.end_activity_check(OTHER_PLAYER_ID)
	# WorkstationSync sends this itself when a real second phone tears the record.
	_sync.update_investigation.rpc_id(1, viewed.to_public_dict())
	_log("%s tore the record you were viewing" % OTHER_PLAYER_ID)


## Flips the power box as whoever is allowed to: the Peddler cuts, a Citizen restores.
func _on_power_pressed() -> void:
	var own_role := _role
	var was_voted_out := _is_voted_out
	_is_voted_out = false
	if _sync.is_power_out:
		_role = RoleRules.Role.CITIZEN
		_sync.request_restore_power.rpc_id(1, POWER_BOX_ID)
	else:
		# Skips the cooldown, so the button always works outside a meeting.
		_state.get_brownout_state().advance_cooldown(BrownoutState.COOLDOWN_SECONDS)
		_role = RoleRules.Role.PEDDLER
		_sync.request_brownout.rpc_id(1, POWER_BOX_ID)
	_role = own_role
	_is_voted_out = was_voted_out
	if _is_meeting_active:
		_log("Refused: power boxes are off during a meeting")


func _on_meeting_pressed() -> void:
	_is_meeting_active = not _is_meeting_active
	_sync.set_meeting_active(_is_meeting_active)
	_meeting_button.text = "End meeting" if _is_meeting_active else "Start meeting"
	_log(
		"Meeting started" if _is_meeting_active else "Meeting ended. Torn genuine records are back"
	)


## A drop loses an unfinished minigame, but keeps a finished result.
func _on_drop_pressed() -> void:
	var lobby := LobbyState.new()
	lobby.players.append(
		PlayerInfo.new(PLAYER_ID, "Ana", false, &"", PlayerInfo.ConnectionState.RECONNECTING)
	)
	_sync.release_missing_players(lobby)
	_sync.notify_check_interrupted.rpc_id(1)
	_log("You dropped and rejoined")


func _on_reset_pressed() -> void:
	if _is_meeting_active:
		_on_meeting_pressed()
	if _sync.is_power_out:
		_on_power_pressed()
	_sync.notify_check_interrupted.rpc_id(1)
	_start_match()
	_log("New match")


# --- Debug panel ---


func _on_panel_pressed() -> void:
	_panel.visible = not _panel.visible


func _on_role_pressed() -> void:
	_role = (RoleRules.Role.PEDDLER if _role == RoleRules.Role.CITIZEN else RoleRules.Role.CITIZEN)
	_role_button.text = "Role: %s" % RoleRules.get_role_name(_role)


func _on_voted_out_pressed() -> void:
	_is_voted_out = not _is_voted_out
	_voted_out_button.text = "Voted out: %s" % ("Yes" if _is_voted_out else "No")


func _on_power_changed(is_power_out: bool) -> void:
	_power_button.text = "Restore power" if is_power_out else "Cut power"
	_log("Power is out" if is_power_out else "Power is back")


func _on_check_requested(physical_id: StringName, post_id: StringName) -> void:
	_log("%s: asked to check %s" % [physical_id, post_id])


func _on_activity_finished(physical_id: StringName) -> void:
	_log("%s: finished the minigame" % physical_id)


func _on_check_cancelled(physical_id: StringName) -> void:
	_log("%s: closed" % physical_id)


## Everything here is host only. A real phone never sees it.
func _describe_host_state() -> String:
	var record_state := _state.get_record_state()
	var lines: Array[String] = []
	var investigation := _state.get_investigation(PLAYER_ID)
	if investigation == null:
		lines.append("Your check: none")
	else:
		var phase_name: String = WorkstationInvestigation.Phase.find_key(
			investigation.current_phase
		)
		lines.append("Your check: %s, %s" % [investigation.post.id, phase_name])
		if investigation.record != null:
			var kind := "fake" if _state.is_viewing_fake(PLAYER_ID) else "genuine"
			lines.append("Record: %s (%s)" % [investigation.record.id, kind])

	var fake_post_ids: Array[StringName] = []
	var closed_post_ids: Array[StringName] = []
	for post: PostResource in situation.posts:
		if record_state.get_active_fake(workstation_resource.workstation_id, post.id) != null:
			fake_post_ids.append(post.id)
		if _state.get_verdict_state().is_post_closed(PLAYER_ID, post.id):
			closed_post_ids.append(post.id)
	var torn_record_ids: Array[StringName] = []
	for record: LostAndFoundRecordResource in genuine_records:
		if record_state.is_torn(record.id):
			torn_record_ids.append(record.id)
	lines.append("Fakes active for: %s" % _join_ids(fake_post_ids))
	lines.append("Torn records: %s" % _join_ids(torn_record_ids))
	lines.append("Posts you closed: %s" % _join_ids(closed_post_ids))
	return "\n".join(lines)


func _join_ids(ids: Array[StringName]) -> String:
	return "none" if ids.is_empty() else ", ".join(ids)


func _log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > LOG_LINES_MAX:
		_log_lines.pop_front()
	_log_label.text = "\n".join(_log_lines)


func _get_open_station() -> LostAndFound:
	for station: LostAndFound in _stations:
		if station.is_open():
			return station
	return _stations[0]


func _get_correct_verdict(post: PostResource) -> VerdictState.Verdict:
	match post.factuality:
		PostResource.Factuality.TRUE:
			return VerdictState.Verdict.SHARE
		PostResource.Factuality.FALSE:
			return VerdictState.Verdict.REPORT
		_:
			return VerdictState.Verdict.UNDECIDED
