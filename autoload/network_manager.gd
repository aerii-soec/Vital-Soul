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
var _peer: MultiplayerPeer
var room_code: String = ""
var internet_session_id: String = ""
var transport_kind: String = "enet"
var _pending_relay: RelayMultiplayerPeer
var _relay_generation: int = 0
var _internet_elapsed: float = 0.0
var _internet_timeout: float = 20.0
var _internet_name: String = "Player"
var _internet_url: String = ""
var _registration_elapsed: Dictionary[int, float] = {}
var _connection_elapsed: float = 0.0
var _loading_elapsed: float = 0.0
var _loaded_peers: Array[int] = []
var _pending_worlds: Dictionary[int, float] = {}
var _resume_address: String = ""
var _resume_credentials: Dictionary[String, String] = {}
var _campaign_identities: Dictionary[String, String] = {}
var _campaign_slots: Dictionary[String, int] = {}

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
	set_process(false)

func host_session(port: int = DEFAULT_PORT, player_name: String = "Player") -> Error:
	if OS.has_feature("web"):
		_set_status("Local / IP hosting is unavailable in browser builds. Use room-code multiplayer.")
		return ERR_UNAVAILABLE

	if state != SessionState.OFFLINE or is_disconnecting or _pending_relay != null:
		return ERR_ALREADY_IN_USE
	if not _valid_port(port):
		return ERR_INVALID_PARAMETER
	var candidate := ENetMultiplayerPeer.new()
	var error := candidate.create_server(port, MAX_PLAYERS - 1, 2)
	if error != OK:
		_set_status("Host failed: " + error_string(error))
		return error
	_peer = candidate
	set_process(true)
	session_port = port
	local_display_name = LobbyPlayer.clean_name(player_name)
	state = SessionState.HOST
	players.append(LobbyPlayer.new(1, local_display_name, 0))
	players[0].player_id = _new_identity_token()
	players[0].profile_id = SaveManager.get_profile_id()
	multiplayer.multiplayer_peer = _peer
	session_started.emit()
	_publish_lobby()
	_set_status("Hosting on UDP port %d" % port)
	return OK

func host_solo_session(player_name: String = "Player") -> Error:
	if state != SessionState.OFFLINE or is_disconnecting or _pending_relay != null:
		return ERR_ALREADY_IN_USE

	# Browser/native solo mode: no sockets, UDP, relay, or Internet required.
	_peer = OfflineMultiplayerPeer.new()
	multiplayer.multiplayer_peer = _peer
	set_process(false)

	local_display_name = LobbyPlayer.clean_name(player_name)
	state = SessionState.HOST
	transport_kind = "offline"
	room_code = ""
	internet_session_id = ""
	match_started = false
	simulation_started = false

	players.clear()
	_loaded_peers.clear()
	_pending_worlds.clear()
	_registration_elapsed.clear()

	var host := LobbyPlayer.new(1, local_display_name, 0)
	host.player_id = _new_identity_token()
	host.profile_id = SaveManager.get_profile_id()
	host.is_registered = true
	host.is_ready = true
	players.append(host)

	session_started.emit()
	_publish_lobby()
	_set_status("Solo game")
	return OK

func join_session(address: String, port: int = DEFAULT_PORT, player_name: String = "Player") -> Error:
	if OS.has_feature("web"):
		_set_status("Local / IP joining is unavailable in browser builds. Use room-code multiplayer.")
		return ERR_UNAVAILABLE

	if state != SessionState.OFFLINE or is_disconnecting or _pending_relay != null:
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
	set_process(true)
	_resume_address = address.strip_edges() + ":" + str(port)
	_connection_elapsed = 0.0
	multiplayer.multiplayer_peer = _peer
	session_started.emit()
	_set_status("Connecting to %s:%d..." % [address.strip_edges(), port])
	return OK

func internet_request_pending() -> bool:
	return _pending_relay != null

func host_internet_room(player_name: String = "Player") -> Error:
	return _request_internet_room(true, "", player_name)

func join_internet_room(code: String, player_name: String = "Player") -> Error:
	code = code.replace(" ", "").replace("\t", "").replace("\n", "").replace("\r", "").to_upper()
	if code.length() != 5:
		_set_status("Enter a five-character room code.")
		return ERR_INVALID_PARAMETER
	for character in code:
		if character not in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789":
			_set_status("The room code contains an invalid character.")
			return ERR_INVALID_PARAMETER
	return _request_internet_room(false, code, player_name)

func _request_internet_room(hosting: bool, code: String, player_name: String) -> Error:
	if state != SessionState.OFFLINE or is_disconnecting or _pending_relay != null: return ERR_ALREADY_IN_USE
	var config := ConfigFile.new()
	config.load("res://config/internet_multiplayer.cfg")
	var url := String(config.get_value("internet", "relay_url", "")).strip_edges()
	if not url.begins_with("wss://"):
		var local_development := OS.is_debug_build() and (url.begins_with("ws://127.0.0.1:") or url.begins_with("ws://localhost:"))
		if not local_development:
			_set_status("Internet rooms are not configured in this build. Play Solo is available." if OS.has_feature("web") else "Internet rooms are not configured in this build. Local/IP play is available.")
			return ERR_UNCONFIGURED
	_internet_url = url
	_internet_name = LobbyPlayer.clean_name(player_name)
	_internet_timeout = clampf(float(config.get_value("internet", "connect_timeout_seconds", 20.0)), 5.0, 60.0)
	_internet_elapsed = 0.0
	_relay_generation += 1
	var candidate := RelayMultiplayerPeer.new()
	candidate.room_ready.connect(_on_internet_room_ready.bind(_relay_generation))
	candidate.failed.connect(_on_relay_failed.bind(_relay_generation))
	var error := candidate.open_room(url, hosting, code, int(config.get_value("internet", "protocol_version", 1)), String(config.get_value("internet", "game_version", "vital-soul-arrival-1")))
	if error != OK:
		_set_status("Could not connect to the room service: " + error_string(error))
		return error
	_pending_relay = candidate
	set_process(true)
	_set_status("Creating Internet room..." if hosting else "Finding room %s..." % code)
	return OK

func cancel_internet_request() -> void:
	if _pending_relay == null: return
	_pending_relay.close()
	_pending_relay = null
	_relay_generation += 1
	_set_status("Room connection cancelled.")
	set_process(is_session_active())

func _on_internet_room_ready(code: String, session_id: String, generation: int) -> void:
	if generation != _relay_generation or _pending_relay == null or state != SessionState.OFFLINE: return
	var candidate := _pending_relay
	_pending_relay = null
	_peer = candidate
	room_code = code
	internet_session_id = session_id
	transport_kind = "relay"
	local_display_name = _internet_name
	_connection_elapsed = 0.0
	# Room codes can be reused; resume secrets must be scoped to the actual session.
	_resume_address = _internet_url + ":" + session_id
	state = SessionState.HOST if candidate.hosting_room() else SessionState.CONNECTING
	if state == SessionState.HOST:
		var host := LobbyPlayer.new(1, local_display_name, 0)
		host.player_id = _new_identity_token()
		host.profile_id = SaveManager.get_profile_id()
		players.append(host)
	multiplayer.multiplayer_peer = candidate
	candidate.activate()
	session_started.emit()
	if state == SessionState.HOST:
		_publish_lobby()
		_set_status("Room %s is open. Share its code." % room_code)
	else:
		_set_status("Joining room %s..." % room_code)

func _on_relay_failed(message: String, generation: int) -> void:
	if generation != _relay_generation: return
	if _pending_relay != null:
		_pending_relay = null
		set_process(false)
		_set_status(message)
	elif transport_kind == "relay" and _peer != null:
		if state == SessionState.HOST and SaveManager.can_save_campaign(): SaveManager.save_campaign()
		_close_session.call_deferred(message)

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
	_registration_elapsed[peer_id] = 0.0
	_publish_lobby()

func _on_peer_disconnected(peer_id: int) -> void:
	if state != SessionState.HOST:
		return
	var player := get_player(peer_id)
	if player != null:
		players.erase(player)
	_loaded_peers.erase(peer_id)
	_pending_worlds.erase(peer_id)
	_registration_elapsed.erase(peer_id)
	# Finish ENet peer removal before publishing to remaining peers.
	_publish_lobby.call_deferred()
	_check_worlds_loaded()

func _on_connected() -> void:
	if state != SessionState.CONNECTING:
		return
	state = SessionState.CLIENT
	_register_name.rpc_id(1, local_display_name, _resume_credentials.get(_resume_address, ""), SaveManager.get_profile_id())
	_set_status("Connected to room %s" % room_code if transport_kind == "relay" else "Connected on port %d" % session_port)

@rpc("any_peer", "call_remote", "reliable")
func _register_name(player_name: String, resume_secret: String = "", profile_id: String = "") -> void:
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
	var original_slot: int=_campaign_slots.get(identity,player.slot)
	for connected in players:
		if connected!=player and connected.slot==original_slot:
			_reject_registration(player.peer_id,"Your previous character slot is occupied. Ask that player to leave before reconnecting.")
			return
	player.slot=original_slot
	player.character_id=PlayableCharacters.for_slot(original_slot)
	_campaign_slots[identity]=original_slot
	player.player_id = identity
	# Profile IDs associate saved history; peer/story authority remains host-issued.
	if profile_id.length() == 32 and profile_id.is_valid_hex_number():
		player.profile_id = profile_id
		for connected in players:
			if connected != player and connected.profile_id == profile_id:
				player.profile_id = "" # Shared desktop profile: avoid sharing another actor's flags.
				break
	_receive_identity.rpc_id(player.peer_id, resume_secret)
	player.display_name = LobbyPlayer.clean_name(player_name)
	player.is_registered = true
	_registration_elapsed.erase(player.peer_id)
	if match_started:
		player.is_ready = true
	_publish_lobby()
	if match_started:
		_pending_worlds[player.peer_id] = 0.0
		_begin_game.rpc_id(player.peer_id)

func _reject_registration(peer_id: int, reason: String) -> void:
	var transport := _peer
	_registration_rejected.rpc_id(peer_id,reason)
	await get_tree().create_timer(0.15).timeout
	if state==SessionState.HOST and _peer==transport and _peer!=null: _peer.disconnect_peer(peer_id)
@rpc("authority", "call_remote", "reliable")
func _registration_rejected(reason: String) -> void:
	if state in [SessionState.CLIENT,SessionState.CONNECTING]: _close_session.call_deferred(reason)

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
	cancel_internet_request()
	if state == SessionState.OFFLINE or is_disconnecting:
		return
	is_disconnecting = true
	_set_status("Disconnecting...")
	lobby_changed.emit()
	if state == SessionState.HOST and not multiplayer.get_peers().is_empty():
		for peer_id in multiplayer.get_peers():
			if _peer is ENetMultiplayerPeer:
				var remote := (_peer as ENetMultiplayerPeer).get_peer(peer_id)
				if remote == null or remote.get_state() != ENetPacketPeer.STATE_CONNECTED: continue
			if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				_host_closed.rpc_id(peer_id)
		await get_tree().create_timer(0.15).timeout
	_close_session("Disconnected")

func is_session_active() -> bool:
	return state != SessionState.OFFLINE

func check_connection_after_resume() -> void:
	# Resume existing sockets; never automatically open a second session.
	if _peer != null and is_session_active() and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_close_session.call_deferred("Connection lost while the app was inactive. Please join again.")

func _process(delta: float) -> void:
	if _pending_relay != null:
		_internet_elapsed += delta
		var pending := _pending_relay
		pending.poll()
		if _pending_relay != null and _internet_elapsed >= _internet_timeout:
			_pending_relay.close()
			_pending_relay = null
			set_process(false)
			_set_status("Room service connection timed out. Try again or play solo." if OS.has_feature("web") else "Room service connection timed out. Try again or use local/IP play.")
	if state == SessionState.HOST and not is_disconnecting:
		for peer_id in _registration_elapsed.keys():
			_registration_elapsed[peer_id] += delta
			if _registration_elapsed[peer_id] >= CONNECT_TIMEOUT_SECONDS:
				_registration_elapsed.erase(peer_id)
				multiplayer.multiplayer_peer.disconnect_peer(peer_id)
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
	set_process(false)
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
	_registration_elapsed.clear()
	_campaign_identities.clear()
	_campaign_slots.clear()
	room_code = ""
	internet_session_id = ""
	transport_kind = "enet"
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
