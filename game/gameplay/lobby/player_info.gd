class_name PlayerInfo
extends RefCounted

# Public lobby roster data only; secret match roles never live here.
var id: String = ""
var display_name: String = ""
var is_host: bool = false
var character_id: String = ""
var connected: bool = true


func _init(
	p_id: String = "",
	p_display_name: String = "",
	p_is_host: bool = false,
	p_character_id: String = "",
	p_connected: bool = true
) -> void:
	id = p_id
	display_name = p_display_name
	is_host = p_is_host
	character_id = p_character_id
	connected = p_connected


func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"is_host": is_host,
		"character_id": character_id,
		"connected": connected,
	}


static func from_dict(data: Dictionary) -> PlayerInfo:
	return PlayerInfo.new(
		str(data.get("id", "")),
		str(data.get("display_name", "")),
		bool(data.get("is_host", false)),
		str(data.get("character_id", "")),
		bool(data.get("connected", true))
	)
