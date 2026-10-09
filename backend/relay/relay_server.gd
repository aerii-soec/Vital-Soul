extends SceneTree
## Session membership and opaque packet routing only. No gameplay models or saves.
const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const HEADER_BYTES := 7
const MAX_PAYLOAD := 262144
const MAX_BUFFER := 1048576
const MAX_ROOMS := 128
const MAX_CONNECTIONS := 640
const MAX_PER_IP := 12
const HANDSHAKE_TIMEOUT_MS := 10000
const IDLE_TIMEOUT_MS := 45000
const ROOM_LIFETIME_MS := 21600000
const PROTOCOL := 1
const GAME_VERSION := "vital-soul-arrival-1"

class Connection extends RefCounted:
	var socket := WebSocketPeer.new()
	var ip: String
	var room_code: String = ""
	var peer_id: int = 0
	var created_ms: int = Time.get_ticks_msec()
	var touched_ms: int = created_ms
	var quota_started_ms: int = created_ms
	var packets_this_second: int = 0
	var bytes_this_second: int = 0
	var removed: bool = false

class Room extends RefCounted:
	var code: String
	var session_id: String
	var peers: Dictionary[int, Connection] = {}
	var next_peer: int = 2 # Never reuse transport IDs within a live session.
	var admission_open: bool = true
	var created_ms: int = Time.get_ticks_msec()

var _listener := TCPServer.new()
var _connections: Array[Connection] = []
var _closing: Array[Connection] = []
var _rooms: Dictionary[String, Room] = {}
var _attempts: Dictionary = {}
var _last_housekeeping: int = 0

func _initialize() -> void:
	Engine.max_fps = 60
	var bind_address := OS.get_environment("RELAY_BIND_ADDRESS")
	if bind_address.is_empty(): bind_address = "127.0.0.1"
	var port := 9080
	if not OS.get_environment("RELAY_PORT").is_empty(): port = int(OS.get_environment("RELAY_PORT"))
	var error := _listener.listen(port, bind_address)
	if error != OK:
		printerr("Relay listen failed: " + error_string(error))
		quit(1)
		return
	print("Vital Soul relay listening on %s:%d; protocol %d" % [bind_address, port, PROTOCOL])

func _process(_delta: float) -> bool:
	while _listener.is_connection_available():
		var stream := _listener.take_connection()
		var ip := stream.get_connected_host()
		var same_ip := 0
		for connection in _connections + _closing:
			if connection.ip == ip: same_ip += 1
		var local_gateway := ip in ["127.0.0.1", "::1"]
		if _connections.size() + _closing.size() >= MAX_CONNECTIONS or (not local_gateway and same_ip >= MAX_PER_IP):
			stream.disconnect_from_host()
			continue
		var connection := Connection.new()
		connection.ip = ip
		connection.socket.inbound_buffer_size = MAX_BUFFER
		connection.socket.outbound_buffer_size = MAX_BUFFER
		connection.socket.max_queued_packets = 256
		connection.socket.heartbeat_interval = 10.0
		if connection.socket.accept_stream(stream) != OK:
			stream.disconnect_from_host()
			continue
		_connections.append(connection)
	for connection in _connections.duplicate():
		if connection.removed: continue
		connection.socket.poll()
		if connection.socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_remove(connection)
			continue
		if connection.socket.get_ready_state() != WebSocketPeer.STATE_OPEN: continue
		var consumed := 0
		while connection.socket.get_available_packet_count() > 0 and not connection.removed and consumed < 128:
			consumed += 1
			var packet: PackedByteArray = connection.socket.get_packet()
			if not _allow_packet(connection, packet.size()): break
			connection.touched_ms = Time.get_ticks_msec()
			if connection.socket.was_string_packet(): _control(connection, packet)
			else: _route(connection, packet)
	# Flush error/close frames without keeping membership or room slots alive.
	for connection in _closing.duplicate():
		connection.socket.poll()
		if connection.socket.get_ready_state() == WebSocketPeer.STATE_CLOSED or Time.get_ticks_msec() - connection.touched_ms > 3000:
			_closing.erase(connection)
	if Time.get_ticks_msec() - _last_housekeeping >= 1000:
		_last_housekeeping = Time.get_ticks_msec()
		_housekeeping()
	return false

func _allow_packet(connection: Connection, bytes: int) -> bool:
	if Time.get_ticks_msec() - connection.quota_started_ms >= 1000:
		connection.quota_started_ms = Time.get_ticks_msec()
		connection.packets_this_second = 0
		connection.bytes_this_second = 0
	connection.packets_this_second += 1
	connection.bytes_this_second += bytes
	if bytes > MAX_PAYLOAD + HEADER_BYTES or connection.packets_this_second > 512 or connection.bytes_this_second > 2097152:
		_reject(connection, "Connection traffic limit exceeded.")
		return false
	return true

func _control(connection: Connection, packet: PackedByteArray) -> void:
	if packet.size() > 4096:
		_reject(connection, "Control message too large.")
		return
	var parsed: Variant = JSON.parse_string(packet.get_string_from_utf8())
	if not parsed is Dictionary:
		_reject(connection, "Invalid room request.")
		return
	var message: Dictionary = parsed
	if not message.get("op") is String:
		_reject(connection, "Invalid room operation.")
		return
	var operation := String(message.get("op", ""))
	if operation == "ping":
		_send(connection, {"op": "pong"})
		return
	if operation in ["create", "join"]:
		if connection.peer_id != 0:
			_reject(connection, "Already in a room.")
			return
		if not _allow_attempt(connection.ip):
			_reject(connection, "Too many room requests. Try again later.")
			return
		if not (message.get("protocol") is int or message.get("protocol") is float) or message.get("protocol") != PROTOCOL or message.get("game_version") != GAME_VERSION:
			_reject(connection, "Game version mismatch. Update both games.")
			return
		if operation == "create": _create(connection)
		else:
			if not message.get("code") is String:
				_reject(connection, "Invalid room code.")
				return
			_join(connection, String(message.code).strip_edges().to_upper())
		return
	var room: Room = _rooms.get(connection.room_code)
	if room == null or connection.peer_id != 1:
		_reject(connection, "Only the host can manage this room.")
		return
	match operation:
		"admission":
			if not message.get("open") is bool: return
			room.admission_open = bool(message.open)
		"kick":
			if not (message.get("peer_id") is float or message.get("peer_id") is int):
				_reject(connection, "Invalid peer ID.")
				return
			var target := int(message.get("peer_id", 0))
			if target > 1 and room.peers.has(target):
				_reject(room.peers[target], "The host removed you from the room.")
		_: _reject(connection, "Unsupported room request.")

func _allow_attempt(ip: String) -> bool:
	var now := Time.get_ticks_msec()
	var history: Dictionary = _attempts.get(ip, {"since": now, "count": 0})
	if now - int(history.since) > 60000: history = {"since": now, "count": 0}
	history.count = int(history.count) + 1
	_attempts[ip] = history
	# A loopback TLS proxy aggregates all users; per-user limits belong at the edge.
	return int(history.count) <= (600 if ip in ["127.0.0.1", "::1"] else 20)

func _create(connection: Connection) -> void:
	if _rooms.size() >= MAX_ROOMS:
		_reject(connection, "The room service is full. Try again later.")
		return
	var code := ""
	for _attempt in range(32):
		code = ""
		for byte in Crypto.new().generate_random_bytes(5): code += ALPHABET[int(byte) % ALPHABET.length()]
		if not _rooms.has(code): break
	if _rooms.has(code):
		_reject(connection, "Could not allocate a room. Try again.")
		return
	var room := Room.new()
	room.code = code
	room.session_id = Crypto.new().generate_random_bytes(16).hex_encode()
	_rooms[code] = room
	connection.room_code = code
	connection.peer_id = 1
	room.peers[1] = connection
	_welcome(connection, room, [])

func _join(connection: Connection, code: String) -> void:
	if code.length() != 5:
		_reject(connection, "Enter a five-character room code.")
		return
	var room: Room = _rooms.get(code)
	if room == null or not room.peers.has(1) or not room.admission_open:
		_reject(connection, "Room not found or no longer open.")
		return
	if room.peers.size() >= 4:
		_reject(connection, "This room already has four players.")
		return
	if room.next_peer >= 2147483647:
		_reject(connection, "This room has expired.")
		return
	connection.room_code = code
	connection.peer_id = room.next_peer
	room.next_peer += 1
	room.peers[connection.peer_id] = connection
	_welcome(connection, room, [1])
	if connection.removed: return
	_send(room.peers[1], {"op": "peer_joined", "peer_id": connection.peer_id})

func _welcome(connection: Connection, room: Room, peers: Array) -> void:
	_send(connection, {"op": "welcome", "code": room.code, "session_id": room.session_id, "peer_id": connection.peer_id, "peers": peers})

func _route(connection: Connection, packet: PackedByteArray) -> void:
	var room: Room = _rooms.get(connection.room_code)
	if room == null or packet.size() <= HEADER_BYTES:
		_reject(connection, "Join a room before sending packets.")
		return
	var target := packet.decode_s32(0)
	var mode := int(packet[4])
	if mode > 2 or packet.decode_u16(5) > 255:
		_reject(connection, "Invalid transport header.")
		return
	var recipients: Array[Connection] = []
	if connection.peer_id == 1:
		for id in room.peers:
			if id != 1 and (target == 0 or target == id or (target < 0 and id != -target)):
				recipients.append(room.peers[id])
	else:
		if target not in [0, 1]:
			_reject(connection, "Clients must address the host.")
			return
		if room.peers.has(1): recipients.append(room.peers[1])
	# A caller never controls sender identity. Replace it from the bound socket.
	packet.encode_s32(0, connection.peer_id)
	for recipient in recipients:
		if recipient.removed: continue
		if mode != 2 and recipient.socket.get_current_outbound_buffered_amount() > 65536: continue
		if recipient.socket.put_packet(packet) != OK:
			_reject(recipient, "Relay queue overloaded. Reconnect to the room.")

func _send(connection: Connection, message: Dictionary) -> void:
	if connection.removed or connection.socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	if connection.socket.send_text(JSON.stringify(message)) != OK: _remove(connection)

func _reject(connection: Connection, message: String) -> void:
	_send(connection, {"op": "error", "message": message})
	connection.socket.close(1008, "Room request rejected")
	_remove(connection)

func _remove(connection: Connection) -> void:
	if connection.removed: return
	connection.removed = true
	_connections.erase(connection)
	if connection.socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		if connection.socket.get_ready_state() != WebSocketPeer.STATE_CLOSING: connection.socket.close(1000, "Session ended")
		connection.touched_ms = Time.get_ticks_msec()
		_closing.append(connection)
	var room: Room = _rooms.get(connection.room_code)
	if room == null: return
	room.peers.erase(connection.peer_id)
	if connection.peer_id == 1:
		_rooms.erase(room.code)
		for remaining in room.peers.values():
			_send(remaining, {"op": "closed"})
			remaining.socket.close(1001, "Host left")
			_remove(remaining)
	else:
		if room.peers.has(1): _send(room.peers[1], {"op": "peer_left", "peer_id": connection.peer_id})

func _housekeeping() -> void:
	var now := Time.get_ticks_msec()
	for connection in _connections.duplicate():
		if (connection.peer_id == 0 and now - connection.created_ms > HANDSHAKE_TIMEOUT_MS) or now - connection.touched_ms > IDLE_TIMEOUT_MS:
			_reject(connection, "Connection expired.")
	for room in _rooms.values():
		if now - room.created_ms > ROOM_LIFETIME_MS and room.peers.has(1):
			_reject(room.peers[1], "The room has reached its session lifetime.")
	for ip in _attempts.keys():
		if now - int(_attempts[ip].since) > 60000: _attempts.erase(ip)

func _finalize() -> void:
	_listener.stop()
	for connection in _connections.duplicate():
		connection.socket.close(1001, "Service stopped")
		_remove(connection)
