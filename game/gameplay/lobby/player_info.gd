class_name PlayerInfo
extends RefCounted

# Public lobby roster data only; secret match roles never live here.
var id: StringName = &""
var display_name: String = ""
var is_host: bool = false
var color_id := &""


func _init(
	p_id: StringName = &"",
	p_display_name: String = "",
	p_is_host: bool = false,
	p_color_id: StringName = &""
) -> void:
	id = p_id
	display_name = p_display_name
	is_host = p_is_host
	color_id = p_color_id


func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"is_host": is_host,
		"color_id": String(color_id),
	}


static func from_dict(data: Dictionary) -> PlayerInfo:
	return PlayerInfo.new(
		StringName(str(data.get("id", ""))),
		str(data.get("display_name", "")),
		bool(data.get("is_host", false)),
		StringName(str(data.get("color_id", "")))
	)
