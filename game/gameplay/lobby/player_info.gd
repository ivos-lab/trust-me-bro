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
# True only while this seat is Reconnecting because of a host handover, not a normal drop.
var is_handing_over: bool = false


func _init(
	p_id: StringName = &"",
	p_display_name: String = "",
	p_is_host: bool = false,
	p_color_id: StringName = &"",
	p_connection_state: ConnectionState = ConnectionState.CONNECTED,
	p_has_hosted: bool = false,
	p_is_handing_over: bool = false
) -> void:
	id = p_id
	display_name = p_display_name
	is_host = p_is_host
	color_id = p_color_id
	connection_state = p_connection_state
	has_hosted = p_has_hosted
	is_handing_over = p_is_handing_over


func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"is_host": is_host,
		"color_id": String(color_id),
		"connection_state": int(connection_state),
		"has_hosted": has_hosted,
		"is_handing_over": is_handing_over
	}


func change_connection_state(p_connection_state: ConnectionState, p_is_handing_over: bool = false) -> void:
	connection_state = p_connection_state
	is_handing_over = p_is_handing_over if p_connection_state == ConnectionState.RECONNECTING else false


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
		bool(data.get("has_hosted", false)),
		bool(data.get("is_handing_over", false))
	)
