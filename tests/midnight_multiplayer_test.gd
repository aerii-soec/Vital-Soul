extends "res://tests/battle_fx_test.gd"
## Four local ENet endpoints in independent Godot multiplayer subtrees.
## Host publishes the production snapshots, clients send only ordinary intent.
## Run with -s res://tests/midnight_multiplayer_test.gd and optionally -- --fx-preview.
const PARTY := 4
const ROOMS := {
	"dummy": &"ArrivalSanctum", "jherome": &"JheromeChamber",
	"nim": &"NimChamber", "vital_pacifist": &"PulseHeart",
}
class Room extends Node:
	var room_id: StringName
class ClientWorld extends LocalWorld:
	var current_room := Room.new()

const LIMIT_MS := 5000
var views: Array[SubViewport] = []
var worlds: Array[ClientWorld] = []
var battles: Array[Node] = []
var links: Array[ENetMultiplayerPeer] = []
var ids: Array[int] = []

func connect_peers() -> bool:
	for i in range(PARTY):
		var screen := SubViewport.new()
		screen.size = Vector2i(640, 360)
		screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(screen)
		views.append(screen)
		var world := ClientWorld.new()
		world.add_child(world.current_room)
		world.offline_mode = false
		screen.add_child(world)
		worlds.append(world)
		var api := MultiplayerAPI.create_default_interface()
		set_multiplayer(api, world.get_path())
		var peer := ENetMultiplayerPeer.new()
		links.append(peer)
		if i == 0:
			peer.set_bind_ip("127.0.0.1")
			if peer.create_server(0, PARTY - 1) != OK: return false
		elif peer.create_client("127.0.0.1", links[0].host.get_local_port()) != OK:
			return false
		api.multiplayer_peer = peer
	var start := Time.get_ticks_msec()
	for world in worlds:
		while world.multiplayer.get_peers().size() != PARTY - 1:
			if Time.get_ticks_msec() - start > LIMIT_MS: return false
			await process_frame
		var id := world.multiplayer.get_unique_id()
		ids.append(id)
		var slot := roster.size()
		roster.append({"peer_id":id, "slot":slot, "name":PlayableCharacters.for_slot(slot).capitalize(), "player_id":str(slot + 1)})
	root.get_node("NetworkManager")._loaded_peers.assign(ids)
	for world in worlds:
		var scene := load("res://scenes/battle/battle.tscn").instantiate() as Node
		world.add_child(scene)
		battles.append(scene)
		# Drive deterministic host ticks below. The normal client input reader
		# would send neutral input on behalf of these unattended viewports.
		scene.controller.state_changed.connect(_pause.bind(scene.controller))
	battle = battles[0]
	controller = battle.controller
	arena = battle.arena
	return true

func _pause(_state: Dictionary, endpoint: Node) -> void:
	endpoint.set_physics_process(false)

func arrived() -> bool:
	for scene in battles:
		var endpoint: Node = scene.controller
		if endpoint.view.get("version", -1) != controller.view.version: return false
		if endpoint.soul_frame.get("battle_id", -1) != controller.battle_id: return false
		if absf(endpoint.soul_frame.get("attack_elapsed", 0.0) - controller._elapsed) > 0.001: return false
	return true

func wait_for_frames() -> bool:
	var start := Time.get_ticks_msec()
	while not arrived():
		if Time.get_ticks_msec() - start > LIMIT_MS: return false
		await process_frame
	return true

func check_damage(name: String) -> void:
	# Inspect the first local frame on receipt. Network transit can exceed a flash.
	var hits: Array[int] = []
	for scene in battles:
		var target := scene.arena.souls.get_node(str(ids[1])) as Node
		target._impact.reset()
		scene.controller.state_changed.connect(
			func(_view: Dictionary) -> void: hits.append(target._impact.frame), CONNECT_ONE_SHOT)
	controller.model.members[1].health -= 1
	controller._publish()
	check(await wait_for_frames(), name + " damage replication")
	check(hits.size() == PARTY and hits.count(0) == PARTY, name + " damage impact on every peer " + str(hits))

func exercise_network(name: String, pattern: String, at: float, personal: bool) -> void:
	for world in worlds: world.current_room.room_id = ROOMS[name]
	controller.battle_id += 1
	controller.enemy = load("res://data/enemies/" + name + ".tres")
	var model: BattleModel = controller.model
	check(model.initialize(roster, controller.enemy), name + " roster")
	model.enemy_state.opening_done = name != "jherome"
	model.turn = 3 if name == "vital_pacifist" else 1
	controller._set_phase(BattleModel.Phase.START)
	# Choose a real attack via the normal rotation, including the creator opening.
	for turn in range(model.turn, model.turn + 64):
		model.turn = turn
		var next: Dictionary = controller._create_attack_state()
		if next.pattern_id == pattern:
			controller._previous_attack_id = &""
			break
	controller._set_phase(BattleModel.Phase.DODGE)
	var packet: Dictionary = controller.attack_state
	check(packet.pattern_id == pattern, name + " selected " + packet.pattern_id)
	if not await wait_for_frames():
		check(false, name + " initial replication")
		return
	for i in range(1, PARTY):
		var endpoint: Node = battles[i].controller
		endpoint._dodge_intent.rpc_id(1, endpoint.view.battle_id, endpoint.view.turn, Vector2.from_angle(i))
	var start := Time.get_ticks_msec()
	while controller._intents.size() < PARTY - 1 and Time.get_ticks_msec() - start < LIMIT_MS:
		await process_frame
	for i in range(1, PARTY):
		var value: Vector2 = controller._intents.get(ids[i], {}).get("movement", Vector2.ZERO)
		check(value.is_equal_approx(Vector2.from_angle(i)), name + " peer input " + str(i))
	for step in range(54):
		controller._elapsed = at + (step + 1) / 60.0
		if BattleJherome.enabled(packet): controller._tick_creator(1.0/60)
		elif BattleNim.enabled(packet): controller._tick_nim(1.0/60)
		elif BattleVital.enabled(packet): controller._tick_vital(1.0/60)
		else: controller._tick_standard_dodge(1.0/60)
		if step % 3 == 0: await process_frame
	check(await wait_for_frames(), name + " position replication")
	for scene in battles:
		scene.arena._attack_sync_time_msec = 0
		scene.arena.queue_redraw()
	await process_frame
	if preview: await RenderingServer.frame_post_draw
	check(var_to_bytes(controller.transport.snapshot).size() <= 1350, name + " frame exceeds packet budget")
	for i in range(PARTY):
		var endpoint: Node = battles[i].controller
		check(endpoint.multiplayer.is_server() == (i == 0), name + " authority")
		check(endpoint.view.attack == controller.view.attack, name + " snapshot")
		check(battles[i].backdrop.room_id == ROOMS[name], name + " room")
		check(endpoint.view.enemy_max_health == controller.model.enemy_max_health, name + " max HP")
		check(battles[i].ui.status._maximum == controller.model.enemy_max_health, name + " UI readout")
		check(endpoint.soul_frame.positions == controller.soul_frame.positions, name + " positions")
		check(endpoint.soul_frame.personal_arenas == controller.soul_frame.personal_arenas, name + " arena data")
		if personal:
			var states: Array = endpoint.soul_frame.get("personal_arenas", [])
			check(states.size() == PARTY and states.any(func(item): return item.peer_id == ids[i]), name + " missing personal arena")
		if preview:
			var file := "user://vs04-network/%s-%s.png" % [name, i + 1]
			check(views[i].get_texture().get_image().save_png(file) == OK, "Save " + file)
	await check_damage(name)
	print("[VS04] ENet ", name, " ", packet.pattern_id, " peers ", ids.size(), " frame ", controller._elapsed)
	controller._set_phase(BattleModel.Phase.IDLE)
	# Let the final reliable snapshot reach all peers before unloading nodes.
	start = Time.get_ticks_msec()
	while battles.any(func(scene): return scene.controller.view.version != controller.view.version):
		if Time.get_ticks_msec() - start > LIMIT_MS:
			check(false, "Battle end replication")
			break
		await process_frame

func run() -> void:
	root.get_node("AudioManager")._ending = "fx_test"
	preview = "--fx-preview" in OS.get_cmdline_user_args()
	if preview: DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://vs04-network"))
	if await connect_peers():
		await exercise_network("dummy", "falling", 0.7, false)
		await exercise_network("jherome", "boss_final_sequence", 11.0, true)
		await exercise_network("nim", "nim_four_separate_lives", 1.4, true)
		await exercise_network("vital_pacifist", "vital_four_names", 1.4, true)
	else:
		check(false, "Could not connect four local ENet peers")
	root.get_node("NetworkManager")._loaded_peers.clear()
	for scene in battles: scene.queue_free()
	await process_frame
	for world in worlds: set_multiplayer(null, world.get_path())
	for peer in links: peer.close()
	for screen in views: screen.queue_free()
	await process_frame
	print("PASS battle UI multiplayer" if failures == 0 else "FAIL battle UI multiplayer %d" % failures)
	await preload("res://tests/audio_cleanup.gd").drain(self)
	quit(int(failures > 0))
