class_name LostAndFoundRecordResource
extends WorkstationRecordResource

## One entry in the Lost and Found logbook. An example of a workstation's own record class.
##
## This workstation's fake clue: the desk logs items only during desk hours, so a fake entry has
## a logged_at outside them.

@export var item_name: String
@export var found_at: String
@export var logged_at: String


func find_problem() -> String:
	if item_name.strip_edges().is_empty():
		return "item_name is empty"
	if found_at.strip_edges().is_empty():
		return "found_at is empty"
	if logged_at.strip_edges().is_empty():
		return "logged_at is empty"
	return ""


func to_public_dict() -> Dictionary:
	var public_fields: Dictionary = super()
	public_fields["item_name"] = item_name
	public_fields["found_at"] = found_at
	public_fields["logged_at"] = logged_at
	return public_fields
