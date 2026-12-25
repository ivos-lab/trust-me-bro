class_name WorkstationRules

## Decides what players may do at workstations, with no node or network dependencies.

# --- Start a check ---


static func validate_check(
	state: WorkstationState, player_id: StringName, physical_id: StringName, post_id: StringName
) -> CheckRefusal:
	if not state.get_workstation_resource(physical_id):
		return CheckRefusal.new(CheckRefusal.Reason.WORKSTATION_UNKNOWN)

	if not state.get_post(post_id):
		return CheckRefusal.new(CheckRefusal.Reason.POST_MISSING)

	if state.get_verdict_state().is_post_closed(player_id, post_id):
		return CheckRefusal.new(CheckRefusal.Reason.POST_CLOSED)

	var brownout_state: BrownoutState = state.get_brownout_state()
	var workstation: WorkstationResource = state.get_workstation_resource(physical_id)

	if brownout_state.is_active() and workstation.requires_power():
		return CheckRefusal.new(CheckRefusal.Reason.WORKSTATION_UNPOWERED)

	return null


static func start_activity_check(
	state: WorkstationState,
	player_id: StringName,
	physical_id: StringName,
	post_id: StringName,
	genuine_records: Array[WorkstationRecordResource],
) -> CheckRefusal:
	var refusal: CheckRefusal = validate_check(state, player_id, physical_id, post_id)
	if refusal != null:
		return refusal

	var workstation_resource: WorkstationResource = state.get_workstation_resource(physical_id)
	if can_resume(state, player_id, workstation_resource.workstation_id, post_id, genuine_records):
		return null

	var post: PostResource = state.get_post(post_id)
	state.start_investigation(player_id, workstation_resource.workstation_id, post)
	return null


# --- Record Related Rules ---


## Picks a record.
## Tries getting one of the following:
## Active fake,
## Unseen records,
## Genuine records.
## Return any seen available records if all are seen already
static func pick_record(
	record_state: WorkstationRecordState,
	workstation_id: StringName,
	player_id: StringName,
	post_id: StringName,
	genuine_records: Array[WorkstationRecordResource],
	rng: RandomNumberGenerator
) -> WorkstationRecordResource:
	var active_fake_record: WorkstationRecordResource = record_state.get_active_fake(
		workstation_id, post_id
	)
	if active_fake_record != null:
		return active_fake_record

	var available_records: Array[WorkstationRecordResource] = genuine_records.filter(
		func(rec: WorkstationRecordResource) -> bool: return not record_state.is_torn(rec.id)
	)
	if available_records.is_empty():
		return null

	var unseen_records: Array[WorkstationRecordResource] = available_records.filter(
		func(rec: WorkstationRecordResource) -> bool:
			return not record_state.has_seen(player_id, post_id, rec.id)
	)

	var record: WorkstationRecordResource = (
		unseen_records[rng.randi() % unseen_records.size()]
		if not unseen_records.is_empty()
		else available_records[rng.randi() % available_records.size()]
	)

	return record


static func tear_record(
	state: WorkstationState, player_id: StringName, role: RoleRules.Role, is_voted_out: bool
) -> bool:
	if not can_tear(role, is_voted_out):
		return false

	var is_viewing_fake := state.is_viewing_fake(player_id)
	var investigation := state.get_investigation(player_id)
	if investigation == null:
		return false
	var post_id := investigation.post.id

	if not state.tear_record(player_id):
		return false

	if role == RoleRules.Role.PEDDLER and is_viewing_fake:
		state.get_record_state().block_planting(post_id)

	return true


static func has_available_record(
	record_state: WorkstationRecordState,
	workstation_id: StringName,
	post_id: StringName,
	genuine_records: Array[WorkstationRecordResource]
) -> bool:
	var active_fake := record_state.get_active_fake(workstation_id, post_id)
	var has_untorn_records := genuine_records.any(
		func(rec: WorkstationRecordResource) -> bool: return not record_state.is_torn(rec.id)
	)

	return active_fake != null or has_untorn_records


static func can_resume(
	state: WorkstationState,
	player_id: StringName,
	workstation_id: StringName,
	post_id: StringName,
	genuine_records: Array[WorkstationRecordResource],
) -> bool:
	var investigation: WorkstationInvestigation = state.get_investigation(player_id)
	if investigation == null:
		return false

	if post_id != investigation.post.id or workstation_id != investigation.workstation_id:
		return false

	match investigation.current_phase:
		WorkstationInvestigation.Phase.RECORD_REVEALED:
			return true
		WorkstationInvestigation.Phase.NOTHING:
			return not has_available_record(
				state.get_record_state(),
				workstation_id,
				post_id,
				genuine_records,
			)
		_:
			return false


# --- Role Related Rules ---


static func can_restore_power(role: RoleRules.Role, is_voted_out: bool) -> bool:
	return RoleRules.is_valid_assigned_role(role) and not is_voted_out


static func can_start_brownout(role: RoleRules.Role, is_voted_out: bool) -> bool:
	return role == RoleRules.Role.PEDDLER and not is_voted_out


static func can_plant(state: WorkstationState, role: RoleRules.Role, is_voted_out: bool) -> bool:
	return (
		role == RoleRules.Role.PEDDLER
		and not is_voted_out
		and not state.get_brownout_state().is_active()
	)


static func can_tear(role: RoleRules.Role, is_voted_out: bool) -> bool:
	return RoleRules.is_valid_assigned_role(role) and not is_voted_out


# --- Minigame Rules ---


static func finish_minigame(
	state: WorkstationState,
	player_id: StringName,
	genuine_records: Array[WorkstationRecordResource],
	rng: RandomNumberGenerator,
) -> bool:
	var player_investigation: WorkstationInvestigation = state.get_investigation(player_id)
	if player_investigation == null:
		return false

	var record_state: WorkstationRecordState = state.get_record_state()

	var selected_record: WorkstationRecordResource = pick_record(
		record_state,
		player_investigation.workstation_id,
		player_id,
		player_investigation.post.id,
		genuine_records,
		rng
	)

	if not state.complete_minigame(player_id, selected_record):
		return false

	if selected_record != null:
		record_state.mark_seen(player_id, player_investigation.post.id, selected_record.id)
	return true


static func cancel_unpowered_minigames(state: WorkstationState) -> Array[StringName]:
	if not state.get_brownout_state().is_active():
		return []

	var cancelled_player_ids: Array[StringName] = []
	for player_id: StringName in state.get_investigating_player_ids():
		var investigation: WorkstationInvestigation = state.get_investigation(player_id)
		var workstation: WorkstationResource = state.get_workstation_by_shared_id(
			investigation.workstation_id
		)
		if workstation == null:
			continue

		if workstation.requires_power():
			if state.cancel_minigame(player_id):
				cancelled_player_ids.append(player_id)

	return cancelled_player_ids


# --- Verdict Rules ---


static func can_give_verdict(state: WorkstationState, player_id: StringName) -> bool:
	var investigation: WorkstationInvestigation = state.get_investigation(player_id)

	if investigation == null or not investigation.can_give_verdict():
		return false

	if state.get_verdict_state().is_post_closed(player_id, investigation.post.id):
		return false

	var workstation: WorkstationResource = state.get_workstation_by_shared_id(
		investigation.workstation_id
	)

	if workstation == null:
		return false

	if workstation.requires_power() and state.get_brownout_state().is_active():
		return false

	return true


static func accept_verdict(state: WorkstationState, player_id: StringName) -> bool:
	if not can_give_verdict(state, player_id):
		return false

	var investigation: WorkstationInvestigation = state.get_investigation(player_id)
	if investigation == null:
		return false

	var post_id: StringName = investigation.post.id
	var verdict_state: VerdictState = state.get_verdict_state()

	verdict_state.close_post(player_id, post_id)
	state.end_activity_check(player_id)

	return true
