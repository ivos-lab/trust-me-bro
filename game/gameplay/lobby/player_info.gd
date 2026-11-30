class_name PlayerInfo
extends RefCounted

# Public lobby roster data only; secret match roles never live here.
var id: String = ""
var display_name: String = ""
var is_host: bool = false


func _init(p_id: String = "", p_display_name: String = "", p_is_host: bool = false) -> void:
	id = p_id
	display_name = p_display_name
	is_host = p_is_host


func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"is_host": is_host,
	}


static func from_dict(data: Dictionary) -> PlayerInfo:
	return PlayerInfo.new(
		str(data.get("id", "")),
		str(data.get("display_name", "")),
		bool(data.get("is_host", false))
	)
