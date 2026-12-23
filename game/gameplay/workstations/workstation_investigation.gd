class_name WorkstationInvestigation

## Represents an active investigation on a workstation.

enum Phase { MINIGAME, RECORD_REVEALED, NOTHING, RECORD_TORN }

var workstation_id: StringName
var post: PostResource
var current_phase := Phase.MINIGAME
var record: WorkstationRecordResource


func _init(p_workstation_id: StringName, p_post: PostResource) -> void:
	workstation_id = p_workstation_id
	post = p_post


## The only fields a phone may receive.
func to_public_dict() -> Dictionary:
	var record_dict: Dictionary = {}
	if record != null:
		record_dict = record.to_public_dict()
	return {
		"post_id": post.id,
		"phase": current_phase,
		"record": record_dict,
	}


func complete_minigame(found_record: WorkstationRecordResource) -> bool:
	if current_phase != Phase.MINIGAME:
		return false

	if found_record == null:
		current_phase = Phase.NOTHING
		return true

	record = found_record
	current_phase = Phase.RECORD_REVEALED
	return true


func tear_record() -> bool:
	if current_phase != Phase.RECORD_REVEALED:
		return false

	record = null
	current_phase = Phase.RECORD_TORN
	return true


func can_give_verdict() -> bool:
	return current_phase == Phase.RECORD_REVEALED
