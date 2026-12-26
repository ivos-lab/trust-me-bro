class_name MockRecordResource
extends WorkstationRecordResource

## A made-up workstation's record, for tests only. It shows what a real workstation overrides.

@export var office_name: String


func find_problem() -> String:
	if office_name.strip_edges().is_empty():
		return "office_name is empty"
	return ""


func to_public_dict() -> Dictionary:
	var public_fields: Dictionary = super()
	public_fields["office_name"] = office_name
	return public_fields
