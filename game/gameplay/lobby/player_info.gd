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
	player_id: StringName = &"",
	player_name: String = "",
	starts_as_host: bool = false,
	chosen_color_id: StringName = &"",
	initial_state: ConnectionState = ConnectionState.CONNECTED,
	hosted_before: bool = false,
	handing_over: bool = false
) -> void:
	id = player_id
	display_name = player_name
	is_host = starts_as_host
	color_id = chosen_color_id
	connection_state = initial_state
	has_hosted = hosted_before
	is_handing_over = handing_over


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


func change_connection_state(new_state: ConnectionState, handing_over: bool = false) -> void:
	connection_state = new_state
	is_handing_over = handing_over if new_state == ConnectionState.RECONNECTING else false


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
