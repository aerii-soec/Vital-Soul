extends Node
## Host-owned session and lobby state. UI and gameplay consume signals/models.

signal roster_changed(count: int)
signal lobby_changed
signal session_started
signal session_ended(reason: String)
signal status_changed(message: String)
signal game_started
signal peer_world_ready(peer_id: int)
signal game_worlds_ready

const MAX_PLAYERS: int = 4
const DEFAULT_PORT: int = 7000
const CONNECT_TIMEOUT_SECONDS: float = 8.0

enum SessionState { OFFLINE, HOST, CONNECTING, CLIENT }
var state: SessionState = SessionState.OFFLINE
var status: String = "Offline"
var players: Array[LobbyPlayer] = []
var player_count: int = 0
var is_disconnecting: bool = false
var session_port: int = DEFAULT_PORT
var local_display_name: String = "Player"
var match_started: bool = false
var simulation_started: bool = false
var _peer: ENetMultiplayerPeer
var _connection_elapsed: float = 0.0
var _loading_elapsed: float = 0.0
var _loaded_peers: Array[int] = []
var _pending_worlds: Dictionary[int, float] = {}
var _resume_address: String = ""
var _resume_credentials: Dictionary[String, String] = {}
var _campaign_identities: Dictionary[String, String] = {}

func get_story_player_id(peer_id: int) -> String:
	if not is_session_active(): return "offline_local"
	var record := get_player(peer_id)
	return record.player_id if record != null and record.is_registered else ""

func _new_identity_token() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

func host_session(port: int = DEFAULT_PORT, player_name: String = "Player") -> Error:
	if state != SessionState.OFFLINE or is_disconnecting:
		return ERR_ALREADY_IN_USE
	if not _valid_port(port):
		return ERR_INVALID_PARAMETER
	var candidate := ENetMultiplayerPeer.new()
	var error := candidate.create_server(port, MAX_PLAYERS - 1, 2)
	if error != OK:
		_set_status("Host failed: " + error_string(error))
		return error
	_peer = candidate
	session_port = port
	local_display_name = LobbyPlayer.clean_name(player_name)
	state = SessionState.HOST
	players.append(LobbyPlayer.new(1, local_display_name, 0))
	players[0].player_id = _new_identity_token()
	multiplayer.multiplayer_peer = _peer
	session_started.emit()
	_publish_lobby()
	_set_status("Hosting on UDP port %d" % port)
	return OK

func join_session(address: String, port: int = DEFAULT_PORT, player_name: String = "Player") -> Error:
	if state != SessionState.OFFLINE or is_disconnecting:
		return ERR_ALREADY_IN_USE
	if not address.strip_edges().is_valid_ip_address():
		_set_status("Enter a valid host IP address.")
		return ERR_INVALID_PARAMETER
	if not _valid_port(port):
		return ERR_INVALID_PARAMETER
	var candidate := ENetMultiplayerPeer.new()
	var error := candidate.create_client(address.strip_edges(), port, 2)
	if error != OK:
		_set_status("Join failed: " + error_string(error))
		return error
	_peer = candidate
	session_port = port
	local_display_name = LobbyPlayer.clean_name(player_name)
	state = SessionState.CONNECTING
	_resume_address = address.strip_edges() + ":" + str(port)
	_connection_elapsed = 0.0
	multiplayer.multiplayer_peer = _peer
	session_started.emit()
	_set_status("Connecting to %s:%d..." % [address.strip_edges(), port])
	return OK

func get_player(peer_id: int) -> LobbyPlayer:
	for player in players:
		if player.peer_id == peer_id:
			return player
	return null

func set_local_ready(ready: bool) -> void:
	if state != SessionState.CLIENT or match_started or is_disconnecting:
		return
	_request_ready.rpc_id(1, ready)

func can_start_game() -> bool:
	if state != SessionState.HOST or match_started or is_disconnecting:
		return false
	if players.is_empty() or players.size() > MAX_PLAYERS:
		return false
	if players.size() != multiplayer.get_peers().size() + 1:
		return false
	for player in players:
		if not player.is_registered or not player.is_ready:
			return false
	return true

func start_game() -> bool:
	if not can_start_game() or not multiplayer.is_server():
		return false
	_begin_game.rpc()
	return true

@rpc("authority", "call_local", "reliable")
func _begin_game() -> void:
	if match_started or not is_session_active() or is_disconnecting:
		return
	match_started = true
	_loading_elapsed = 0.0
	_loaded_peers.clear()
	game_started.emit()
	# Main builds the world synchronously. Only then acknowledge its spawner.
	if multiplayer.is_server():
		_loaded_peers.append(1)
		_check_worlds_loaded()
	else:
		_world_loaded.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _world_loaded() -> void:
	if state != SessionState.HOST or not match_started or is_disconnecting:
		return
	var sender := multiplayer.get_remote_sender_id()
	var participant := get_player(sender)
	if participant == null or not participant.is_registered or sender in _loaded_peers:
		return
	_loaded_peers.append(sender)
	_pending_worlds.erase(sender)
	if simulation_started:
		_simulation_ready.rpc_id(sender)
		peer_world_ready.emit(sender)
	else:
		_check_worlds_loaded()

func _check_worlds_loaded() -> void:
	if state != SessionState.HOST or not match_started or simulation_started or is_disconnecting:
		return
	for player in players:
		if player.peer_id not in _loaded_peers:
			return
	_simulation_ready.rpc()

@rpc("authority", "call_local", "reliable")
func _simulation_ready() -> void:
	if simulation_started or not match_started:
		return
	simulation_started = true
	if multiplayer.is_server():
		game_worlds_ready.emit()

func _on_peer_connected(peer_id: int) -> void:
	if state != SessionState.HOST:
		return
	if is_disconnecting or players.size() >= MAX_PLAYERS:
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
		return
	if get_player(peer_id) != null:
		return
	var used_slots: Array[int] = []
	for player in players:
		used_slots.append(player.slot)
	var slot := 0
	while slot in used_slots:
		slot += 1
	players.append(LobbyPlayer.new(peer_id, "Player %d" % (slot + 1), slot))
	_publish_lobby()

func _on_peer_disconnected(peer_id: int) -> void:
	if state != SessionState.HOST:
		return
	var player := get_player(peer_id)
	if player != null:
		players.erase(player)
	_loaded_peers.erase(peer_id)
	_pending_worlds.erase(peer_id)
	# Finish ENet peer removal before publishing to remaining peers.
	_publish_lobby.call_deferred()
	_check_worlds_loaded()

func _on_connected() -> void:
	if state != SessionState.CONNECTING:
		return
	state = SessionState.CLIENT
	_register_name.rpc_id(1, local_display_name, _resume_credentials.get(_resume_address, ""))
	_set_status("Connected on port %d" % session_port)

@rpc("any_peer", "call_remote", "reliable")
func _register_name(player_name: String, resume_secret: String = "") -> void:
	if state != SessionState.HOST or is_disconnecting:
		return
	var player := get_player(multiplayer.get_remote_sender_id())
	if player == null or player.is_registered:
		return
	var identity := _campaign_identities.get(resume_secret, "") as String
	if not identity.is_empty():
		for connected in players:
			if connected.player_id == identity:
				multiplayer.multiplayer_peer.disconnect_peer(player.peer_id)
				return
	else:
		identity = _new_identity_token()
		resume_secret = _new_identity_token()
		_campaign_identities[resume_secret] = identity
	player.player_id = identity
	_receive_identity.rpc_id(player.peer_id, resume_secret)
	player.display_name = LobbyPlayer.clean_name(player_name)
	player.is_registered = true
	if match_started:
		player.is_ready = true
	_publish_lobby()
	if match_started:
		_pending_worlds[player.peer_id] = 0.0
		_begin_game.rpc_id(player.peer_id)

@rpc("authority", "call_remote", "reliable")
func _receive_identity(resume_secret: String) -> void:
	_resume_credentials[_resume_address] = resume_secret

@rpc("any_peer", "call_remote", "reliable")
func _request_ready(ready: bool) -> void:
	if state != SessionState.HOST or match_started or is_disconnecting:
		return
	# Caller supplies only readiness; their identity comes from the RPC sender.
	var player := get_player(multiplayer.get_remote_sender_id())
	if player == null or player.is_host or not player.is_registered:
		return
	player.is_ready = ready
	_publish_lobby()

func _publish_lobby() -> void:
	if state != SessionState.HOST or is_disconnecting:
		return
	var snapshot: Array = []
	for player in players:
		snapshot.append(player.to_wire())
	if not multiplayer.get_peers().is_empty():
		_receive_lobby.rpc(snapshot)
	_emit_lobby_changed()

@rpc("authority", "call_remote", "reliable")
func _receive_lobby(snapshot: Array) -> void:
	if state != SessionState.CLIENT and state != SessionState.CONNECTING:
		return
	players.clear()
	for record in snapshot:
		players.append(LobbyPlayer.from_wire(record))
	_emit_lobby_changed()

func _emit_lobby_changed() -> void:
	player_count = players.size()
	roster_changed.emit(player_count)
	lobby_changed.emit()

func disconnect_session() -> void:
	if state == SessionState.OFFLINE or is_disconnecting:
		return
	is_disconnecting = true
	_set_status("Disconnecting...")
	lobby_changed.emit()
	if state == SessionState.HOST and not multiplayer.get_peers().is_empty():
		for peer_id in multiplayer.get_peers():
			var remote := _peer.get_peer(peer_id)
			if remote != null and remote.get_state() == ENetPacketPeer.STATE_CONNECTED:
				_host_closed.rpc_id(peer_id)
		await get_tree().create_timer(0.15).timeout
	_close_session("Disconnected")

func is_session_active() -> bool:
	return state != SessionState.OFFLINE

func _process(delta: float) -> void:
	if state == SessionState.CONNECTING and not is_disconnecting:
		_connection_elapsed += delta
		if _connection_elapsed >= CONNECT_TIMEOUT_SECONDS:
			_close_session("Connection timed out (host unavailable or session full).")
	if state == SessionState.HOST and match_started and not simulation_started and not is_disconnecting:
		_loading_elapsed += delta
		if _loading_elapsed >= CONNECT_TIMEOUT_SECONDS:
			disconnect_session()

	if state == SessionState.HOST and simulation_started and not is_disconnecting:
		for peer_id in _pending_worlds.keys():
			_pending_worlds[peer_id] += delta
			if _pending_worlds[peer_id] >= CONNECT_TIMEOUT_SECONDS:
				_pending_worlds.erase(peer_id)
				multiplayer.multiplayer_peer.disconnect_peer(peer_id)

func _on_connection_failed() -> void:
	if state == SessionState.CONNECTING:
		_close_session.call_deferred("Connection failed (host unavailable or session full).")

func _on_server_disconnected() -> void:
	if state == SessionState.CLIENT or state == SessionState.CONNECTING:
		_close_session.call_deferred("Host disconnected")

@rpc("authority", "call_remote", "reliable")
func _host_closed() -> void:
	if state == SessionState.CLIENT or state == SessionState.CONNECTING:
		_close_session.call_deferred("Host closed the session")

func _close_session(reason: String) -> void:
	if state == SessionState.OFFLINE:
		return
	state = SessionState.OFFLINE
	is_disconnecting = false
	if _peer != null:
		_peer.close()
	_peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	player_count = 0
	match_started = false
	simulation_started = false
	_loaded_peers.clear()
	_pending_worlds.clear()
	_campaign_identities.clear()
	session_ended.emit(reason)
	_emit_lobby_changed()
	_set_status(reason)

func _valid_port(port: int) -> bool:
	if port < 1024 or port > 65535:
		_set_status("Port must be between 1024 and 65535.")
		return false
	return true

func _set_status(message: String) -> void:
	status = message
	status_changed.emit(message)
func get_loaded_peers() -> Array[int]:
	return _loaded_peers.duplicate()

func is_peer_world_loaded(peer_id: int) -> bool:
	return peer_id in _loaded_peers
