class_name FarmRecordResource
extends WorkstationRecordResource

## One quote from a talking carabao at the Farm debug workstation.
##
## Template for Sari-Sari Store: the fake clue is when account_kind claims firsthand knowledge
## while body reads like secondhand rumor.

@export var speaker_name: String
@export var account_kind: String


func find_problem() -> String:
	if speaker_name.strip_edges().is_empty():
		return "speaker_name is empty"
	if account_kind.strip_edges().is_empty():
		return "account_kind is empty"
	return ""


func to_public_dict() -> Dictionary:
	var public_fields: Dictionary = super()
	public_fields["speaker_name"] = speaker_name
	public_fields["account_kind"] = account_kind
	return public_fields
