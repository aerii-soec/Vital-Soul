class_name RelayMultiplayerPeer
extends MultiplayerPeerExtension
## Star transport: host is 1, clients only exchange gameplay packets with host.
## WebSocket upgrades unreliable traffic to reliable delivery; metadata is retained.
signal room_ready(code: String, session_id: String)
signal failed(message: String)
const MAX_PACKET_BYTES: int = 262144
const MAX_BUFFER_BYTES: int = 1048576
const HEADER_BYTES: int = 7
var room_code: String = ""
var session_id: String = ""
var _socket := WebSocketPeer.new()
var _status: MultiplayerPeer.ConnectionStatus = MultiplayerPeer.CONNECTION_DISCONNECTED
var _id: int = 1
var _hosting: bool = false
var _activated: bool = false
var _closed: bool = false
var _sent_hello: bool = false
var _hello: Dictionary = {}
var _packets: Array[Dictionary] = []
var _packet_head: int = 0
var _events: Array[Dictionary] = []
var _members: Array[int] = []
var _mode: MultiplayerPeer.TransferMode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
var _channel: int = 0
var _target: int = 0
var _refuse: bool = false
var _last_ping: int = 0

func open_room(url: String, hosting: bool, code: String, protocol: int, game_version: String) -> Error:
	_hosting = hosting
	_hello = {"op": "create" if hosting else "join", "code": code, "protocol": protocol, "game_version": game_version}
	_socket.inbound_buffer_size = MAX_BUFFER_BYTES
	_socket.outbound_buffer_size = MAX_BUFFER_BYTES
	_socket.max_queued_packets = 256
	_socket.heartbeat_interval = 10.0
	var error := _socket.connect_to_url(url)
	if error == OK: _status = MultiplayerPeer.CONNECTION_CONNECTING
	return error

func activate() -> void:
	# Emit membership only after SceneMultiplayer is attached to this peer.
	_activated = true

func hosting_room() -> bool:
	return _hosting

func _poll() -> void:
	if _closed: return
	if _packet_head >= 128:
		_packets = _packets.slice(_packet_head)
		_packet_head = 0
	_socket.poll()
	var socket_state := _socket.get_ready_state()
	if socket_state == WebSocketPeer.STATE_CLOSED:
		_fail("Relay connection closed. Return to Multiplayer to reconnect.")
		return
	if socket_state != WebSocketPeer.STATE_OPEN: return
	if not _sent_hello:
		_sent_hello = true
		_send_control(_hello)
	if Time.get_ticks_msec() - _last_ping >= 15000:
		_last_ping = Time.get_ticks_msec()
		_send_control({"op": "ping"})
	while _socket.get_available_packet_count() > 0 and not _closed:
		var packet := _socket.get_packet()
		if _socket.was_string_packet(): _control(packet.get_string_from_utf8())
		else: _incoming(packet)
	if _activated:
		while not _events.is_empty() and not _closed:
			var event: Dictionary = _events.pop_front()
			if event.connected: peer_connected.emit(int(event.peer_id))
			else: peer_disconnected.emit(int(event.peer_id))

func _control(text: String) -> void:
	if text.length() > 4096: return _fail("Invalid relay response.")
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary: return _fail("Invalid relay response.")
	var message: Dictionary = parsed
	if not message.get("op") is String: return _fail("Invalid relay operation.")
	match message.get("op", ""):
		"welcome":
			if _status != MultiplayerPeer.CONNECTION_CONNECTING: return
			if not _valid_peer_value(message.get("peer_id")) or not message.get("code") is String or not message.get("session_id") is String or not message.get("peers") is Array:
				return _fail("Invalid relay session.")
			var assigned := int(message.get("peer_id", 0))
			if assigned < 1 or assigned > 2147483647 or (_hosting and assigned != 1) or (not _hosting and assigned == 1):
				return _fail("Invalid relay identity.")
			room_code = String(message.get("code", ""))
			session_id = String(message.get("session_id", ""))
			if room_code.length() != 5 or session_id.length() != 32 or not session_id.is_valid_hex_number(): return _fail("Invalid relay session.")
			for character in room_code:
				if character not in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789": return _fail("Invalid relay code.")
			var peers: Array = message.peers
			if (_hosting and not peers.is_empty()) or (not _hosting and (peers.size() != 1 or peers[0] != 1)):
				return _fail("Invalid relay topology.")
			_id = assigned
			for member in peers:
				_queue_member(int(member), true)
			_status = MultiplayerPeer.CONNECTION_CONNECTED
			room_ready.emit(room_code, session_id)
		"peer_joined", "peer_left":
			if not _valid_peer_value(message.get("peer_id")): return _fail("Invalid relay member.")
			_queue_member(int(message.peer_id), message.op == "peer_joined")
		"error":
			_fail(String(message.message).left(160) if message.get("message") is String else "Room unavailable.")
		"closed": _fail("The host closed the room.")
		"pong": pass
		_: _fail("Unsupported relay protocol.")

func _valid_peer_value(value: Variant) -> bool:
	if value is int: return value > 0 and value <= 2147483647
	return value is float and is_finite(value) and value == floor(value) and value > 0 and value <= 2147483647

func _queue_member(id: int, connected: bool) -> void:
	if id <= 0 or id == _id or (not _hosting and id != 1): return
	if connected:
		if id in _members: return
		_members.append(id)
	else:
		if id not in _members: return
		_members.erase(id)
		# Drop already queued packets from a departed connection.
		_packets = _packets.slice(_packet_head).filter(func(packet: Dictionary) -> bool: return int(packet.peer_id) != id)
		_packet_head = 0
	_events.append({"peer_id": id, "connected": connected})

func _incoming(packet: PackedByteArray) -> void:
	if _status != MultiplayerPeer.CONNECTION_CONNECTED or packet.size() <= HEADER_BYTES or packet.size() > MAX_PACKET_BYTES + HEADER_BYTES:
		return _fail("Invalid relay packet.")
	var sender := packet.decode_s32(0)
	var mode := int(packet[4])
	var channel := packet.decode_u16(5)
	if sender not in _members or mode > 2 or channel > 255: return _fail("Invalid relay packet sender.")
	if _get_available_packet_count() >= 256: return _fail("Relay receive queue overloaded.")
	_packets.append({"peer_id": sender, "mode": mode, "channel": channel, "data": packet.slice(HEADER_BYTES)})

func _send_control(message: Dictionary) -> void:
	if _socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	if _socket.send_text(JSON.stringify(message)) != OK: _fail("Relay control queue overloaded.")

func _put_packet_script(buffer: PackedByteArray) -> Error:
	if _status != MultiplayerPeer.CONNECTION_CONNECTED or _closed: return ERR_UNCONFIGURED
	if buffer.is_empty() or buffer.size() > MAX_PACKET_BYTES: return ERR_INVALID_PARAMETER
	if not _hosting and _target not in [0, 1]: return ERR_UNAUTHORIZED
	# Avoid building a long queue of stale movement packets on a slow TCP link.
	if _mode != MultiplayerPeer.TRANSFER_MODE_RELIABLE and _socket.get_current_outbound_buffered_amount() > 65536: return OK
	var packet := PackedByteArray()
	packet.resize(HEADER_BYTES)
	packet.encode_s32(0, _target)
	packet[4] = _mode
	packet.encode_u16(5, _channel)
	packet.append_array(buffer)
	var error := _socket.put_packet(packet)
	if error != OK: _fail("Relay send queue overloaded.")
	return error

func _get_packet_script() -> PackedByteArray:
	if _get_available_packet_count() == 0: return PackedByteArray()
	var data: PackedByteArray = _packets[_packet_head].data
	_packet_head += 1
	if _packet_head == _packets.size():
		_packets.clear()
		_packet_head = 0
	return data
func _get_available_packet_count() -> int: return _packets.size() - _packet_head
func _get_packet_peer() -> int: return int(_packets[_packet_head].peer_id) if _get_available_packet_count() > 0 else 0
func _get_packet_channel() -> int: return int(_packets[_packet_head].channel) if _get_available_packet_count() > 0 else 0
func _get_packet_mode() -> MultiplayerPeer.TransferMode:
	return int(_packets[_packet_head].mode) as MultiplayerPeer.TransferMode if _get_available_packet_count() > 0 else MultiplayerPeer.TRANSFER_MODE_RELIABLE
func _get_connection_status() -> MultiplayerPeer.ConnectionStatus: return _status
func _get_unique_id() -> int: return _id
func _is_server() -> bool: return _hosting
func _is_server_relay_supported() -> bool: return false
func _get_max_packet_size() -> int: return MAX_PACKET_BYTES
func _get_transfer_mode() -> MultiplayerPeer.TransferMode: return _mode
func _set_transfer_mode(mode: MultiplayerPeer.TransferMode) -> void: _mode = mode
func _get_transfer_channel() -> int: return _channel
func _set_transfer_channel(channel: int) -> void: _channel = clampi(channel, 0, 255)
func _set_target_peer(peer: int) -> void: _target = peer
func _is_refusing_new_connections() -> bool: return _refuse
func _set_refuse_new_connections(enable: bool) -> void:
	_refuse = enable
	if _hosting: _send_control({"op": "admission", "open": not enable})
func _disconnect_peer(peer: int, _force: bool) -> void:
	if _hosting: _send_control({"op": "kick", "peer_id": peer})
	elif peer == 1: _close()
func _close() -> void:
	_closed = true
	_status = MultiplayerPeer.CONNECTION_DISCONNECTED
	_socket.close(1000, "Leaving room")
	_packets.clear()
	_packet_head = 0
	_events.clear()
	_members.clear()
func _fail(message: String) -> void:
	if _closed: return
	_close()
	failed.emit(message)
