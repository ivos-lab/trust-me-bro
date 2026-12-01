class_name LanDiscovery
extends RefCounted

# shortcut: UDP broadcast discovery (/24 subnet + 255.255.255.255); add mDNS/Bonjour or Android MulticastLock if routers block UDP broadcast.
# Finds which LAN IP is hosting a 5-character lobby code without touching ENet or RPCs.

signal host_found(host_ip: String, port: int)
signal timed_out()

const DISCOVERY_PORT: int = 42424
const DISCOVER_PREFIX: String = "TMB_DISCOVER:"
const REPLY_PREFIX: String = "TMB_LOBBY:"
const DISCOVERY_TIMEOUT_SEC: float = 2.5
const PROBE_INTERVAL_SEC: float = 0.5

var _udp: PacketPeerUDP = null
var _is_host: bool = false
var _lobby_code: String = ""
var _enet_port: int = 0
var _elapsed: float = 0.0
var _probe_cooldown: float = 0.0


# Keeps replying even during IN_MATCH so late joiners reach ENet and get "Match already in progress".
func start_host(lobby_code: String, enet_port: int) -> bool:
	stop()
	var socket: PacketPeerUDP = PacketPeerUDP.new()
	socket.set_broadcast_enabled(true)
	if socket.bind(DISCOVERY_PORT, "0.0.0.0") != OK:
		socket.close()
		push_warning("LanDiscovery: UDP port %d unavailable; manual Host IP still works." % DISCOVERY_PORT)
		return false

	_udp = socket
	_is_host = true
	_lobby_code = LobbyRules.normalize_code(lobby_code)
	_enet_port = enet_port
	return true


func start_client(lobby_code: String) -> bool:
	stop()
	var socket: PacketPeerUDP = PacketPeerUDP.new()
	socket.set_broadcast_enabled(true)
	if socket.bind(0, "0.0.0.0") != OK:
		socket.close()
		return false

	_udp = socket
	_is_host = false
	_lobby_code = LobbyRules.normalize_code(lobby_code)
	_elapsed = 0.0
	_probe_cooldown = 0.0
	_send_probes()
	return true


func poll(delta: float) -> void:
	if _udp == null:
		return
	if _is_host:
		_poll_host()
	else:
		_poll_client(delta)


func stop() -> void:
	if _udp != null:
		_udp.close()
		_udp = null
	_is_host = false
	_lobby_code = ""
	_enet_port = 0
	_elapsed = 0.0
	_probe_cooldown = 0.0


func _send_probes() -> void:
	if _udp == null or _lobby_code.is_empty():
		return
	var payload: PackedByteArray = (DISCOVER_PREFIX + _lobby_code).to_utf8_buffer()
	for target: String in _get_broadcast_targets():
		if _udp.set_dest_address(target, DISCOVERY_PORT) == OK:
			_udp.put_packet(payload)


# Includes /24 subnet broadcasts alongside 255.255.255.255 because Android hotspots often drop limited broadcasts.
func _get_broadcast_targets() -> PackedStringArray:
	var targets: PackedStringArray = PackedStringArray(["255.255.255.255", "127.0.0.1"])
	for addr: String in IP.get_local_addresses():
		if addr.contains(":") or not addr.contains("."):
			continue
		if addr.begins_with("127.") or addr.begins_with("169.254."):
			continue
		var octets: PackedStringArray = addr.split(".")
		if octets.size() == 4:
			var subnet_broadcast: String = "%s.%s.%s.255" % [octets[0], octets[1], octets[2]]
			if not targets.has(subnet_broadcast):
				targets.append(subnet_broadcast)
	return targets


func _poll_host() -> void:
	while _udp != null and _udp.get_available_packet_count() > 0:
		var packet: PackedByteArray = _udp.get_packet()
		if _udp.get_packet_error() != OK:
			continue

		var msg: String = packet.get_string_from_utf8().strip_edges()
		if not msg.begins_with(DISCOVER_PREFIX):
			continue
		if LobbyRules.normalize_code(msg.substr(DISCOVER_PREFIX.length())) != _lobby_code:
			continue

		var reply: String = "%s%s:%d" % [REPLY_PREFIX, _lobby_code, _enet_port]
		if _udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port()) == OK:
			_udp.put_packet(reply.to_utf8_buffer())


func _poll_client(delta: float) -> void:
	while _udp != null and _udp.get_available_packet_count() > 0:
		var packet: PackedByteArray = _udp.get_packet()
		if _udp.get_packet_error() != OK:
			continue

		var sender_ip: String = _udp.get_packet_ip()
		var msg: String = packet.get_string_from_utf8().strip_edges()
		if not msg.begins_with(REPLY_PREFIX):
			continue

		var body: PackedStringArray = msg.substr(REPLY_PREFIX.length()).split(":")
		if body.size() == 2 and LobbyRules.normalize_code(body[0]) == _lobby_code and body[1].is_valid_int():
			var port: int = int(body[1])
			stop()
			host_found.emit(sender_ip, port)
			return

	_elapsed += delta
	_probe_cooldown += delta
	if _elapsed >= DISCOVERY_TIMEOUT_SEC:
		stop()
		timed_out.emit()
	elif _probe_cooldown >= PROBE_INTERVAL_SEC:
		_probe_cooldown = 0.0
		_send_probes()
