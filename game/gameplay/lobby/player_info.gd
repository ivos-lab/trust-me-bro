class_name PlayerInfo
extends RefCounted


enum ConnectionState {
	CONNECTED,
	RECONNECTING,
	OUT
}

# Public lobby roster data only; secret match roles never live here.
var id: StringName = &""
var display_name: String = ""
var is_host: bool = false
var color_id: StringName = &""
var connection_state: ConnectionState = ConnectionState.CONNECTED
var has_hosted: bool = false


func _init(
	p_id: StringName = &"",
	p_display_name: String = "",
	p_is_host: bool = false,
	p_color_id: StringName = &"",
	p_connection_state: ConnectionState = ConnectionState.CONNECTED,
	p_has_hosted: bool = false
) -> void:
	id = p_id
	display_name = p_display_name
	is_host = p_is_host
	color_id = p_color_id
	connection_state = p_connection_state
	has_hosted = p_has_hosted


func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"is_host": is_host,
		"color_id": String(color_id),
		"connection_state": int(connection_state),
		"has_hosted": has_hosted
	}


func change_connection_state(p_connection_state: ConnectionState) -> void:
	connection_state = p_connection_state


static func from_dict(data: Dictionary) -> PlayerInfo:
	# A packet may carry a number outside the enum; fall back to CONNECTED.
	var raw_state: int = int(data.get("connection_state", ConnectionState.CONNECTED))
	if not raw_state in ConnectionState.values():
		raw_state = ConnectionState.CONNECTED
	return PlayerInfo.new(
		StringName(str(data.get("id", ""))),
		str(data.get("display_name", "")),
		bool(data.get("is_host", false)),
		StringName(str(data.get("color_id", ""))),
		raw_state as ConnectionState,
		bool(data.get("has_hosted", false))
	)
