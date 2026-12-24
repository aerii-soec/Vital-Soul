extends RefCounted
## Room-local observations only. The authoritative player body is anchored at
## the feet. The sprite origin and client prediction do not drive the cadence.
const Scenery := preload("res://scripts/world/room_scenery.gd")
const SURFACES := {
	"grass": &"step_grass", "dirt": &"step_dirt", "stone": &"step_stone",
	"cobble": &"step_cobble", "wood": &"step_wood", "metal": &"step_metal",
	"carpet": &"step_carpet", "wet": &"step_wet",
}
const STRIDE := 21.0
const GREEN := ["forest_trail", "willows", "sacred_oak", "memorial", "gravity", "autumn"]
const PLANKS := ["stage", "foyer", "records", "library", "empty_house", "strings", "jherome_chamber"]
const STEEL := ["workbench", "relay", "soundworks", "fracture", "bridge"]
var _room: Node2D
var _floor := ""
var _base := "stone"
var _layers: Array[TileMapLayer] = []
var _bridge: Node2D
var _stride := {}
var _replicas := {}
var _listener: AudioListener2D

func enter(room: Node) -> void:
	clear()
	if not room is Node2D: return
	_room = room
	_floor = Scenery.surface(room.room_id).get_file() if "room_id" in room else ""
	if _floor in GREEN: _base = "grass"
	elif _floor in PLANKS: _base = "wood"
	elif _floor in STEEL: _base = "metal"
	elif _floor in ["rain", "stillfall"]: _base = "wet"
	elif _floor in ["town_square", "service_yard", "old_quarter", "lastlight"]: _base = "cobble"
	else: _base = "stone"
	for layer: TileMapLayer in room.find_children("*", "TileMapLayer", true, false):
		if layer.tile_set != null: _layers.append(layer)
	_layers.reverse()
	if _floor == "willows":
		for item in room.find_children("*", "Node2D", true, false):
			if "bridge_flag" in item and "bridge_position" in item and item.bridge_flag != "":
				_bridge = item
				break
	# The descriptor restores existing revisions before the first deferred call.
	# Listen to the existing room synchronizer, without introducing another RPC.
	if not room.multiplayer.is_server():
		_watch.call_deferred(room.get_instance_id())

func _watch(id: int) -> void:
	if not is_instance_valid(_room) or _room.get_instance_id() != id: return
	var objects := _room.get_node_or_null("Objects")
	if not objects: return
	for obj in objects.find_children("*", "", true, false):
		if "revision" in obj and "interaction_id" in obj: _replicas[obj] = obj.revision
	for sync: MultiplayerSynchronizer in _room.find_children("*", "MultiplayerSynchronizer", true, false):
		if sync.synchronized.is_connected(_replicated): continue
		sync.synchronized.connect(_replicated)
		sync.delta_synchronized.connect(_replicated)

func _replicated() -> void:
	for obj in _replicas:
		if not is_instance_valid(obj): continue
		var revision := int(obj.revision)
		if revision > int(_replicas[obj]): AudioManager.interaction(obj, true)
		_replicas[obj] = revision

func clear() -> void:
	_room = null
	_bridge = null
	_layers.clear()
	_replicas.clear()
	_floor = ""
	reset_steps()
	if is_instance_valid(_listener):
		_listener.clear_current()
		_listener.queue_free()
		_listener = null

func reset_steps() -> void:
	_stride.clear()

func terrain(point: Vector2) -> String:
	if not is_instance_valid(_room): return "stone"
	if is_instance_valid(_bridge) and StoryManager.get_global(_bridge.bridge_flag, false):
		var d: Vector2 = (_bridge.to_local(point) - _bridge.bridge_position).abs()
		if d.x <= 29 and d.y <= 24: return "wood"
	if _floor == "nim_chamber" and Rect2(257, 180, 126, 61).has_point(_room.to_local(point)):
		return "carpet"
	# Scenery hides the original tiles but retains their real authored coverage.
	for layer in _layers:
		if not is_instance_valid(layer) or not layer.enabled: continue
		var cell := layer.local_to_map(layer.to_local(point))
		if layer.get_cell_source_id(cell) < 0: continue
		if layer.tile_set.get_custom_data_layer_by_name("footstep") >= 0:
			var tile := layer.get_cell_tile_data(cell)
			if tile:
				var custom := String(tile.get_custom_data("footstep"))
				if SURFACES.has(custom): return custom
		match layer.name:
			&"WaterChannel": return "wet"
			&"RootBank", &"Bank", &"HighBank", &"Hills": return "grass"
			&"WindingTrail", &"OldPath", &"Path", &"Road":
				if _base == "grass": return "dirt"
				if _floor == "fracture": return "stone"
				return _base
			&"MaintainedStreet", &"RepairedRoad", &"MainStreet", &"TownTerrace":
				return _base if _base in ["metal", "wet"] else "cobble"
			&"ShelterGround": return "wood"
	return _base

func step(actor: CharacterBody2D, point: Vector2, moving: bool, mixer: Node) -> void:
	if not is_instance_valid(_room): return
	var local: bool = actor.peer_id == actor.multiplayer.get_unique_id()
	if local:
		if not is_instance_valid(_listener):
			_listener = AudioListener2D.new()
			mixer.add_child(_listener)
			_listener.make_current()
		_listener.global_position = point
	var id := actor.get_instance_id()
	var track: Dictionary = _stride.get(id, {})
	if track.is_empty():
		_stride[id] = {"pos": point, "walked": 0.0}
		return
	var distance := point.distance_to(track.pos)
	track.pos = point
	if not moving or distance > 24 or actor.get_tree().paused or SaveManager.is_loading_campaign():
		track.walked = 0.0
		return
	if distance < 0.05: return
	track.walked += distance
	if track.walked < STRIDE: return
	track.walked = fmod(track.walked, STRIDE)
	mixer.play(SURFACES[terrain(point)], 0.0 if local else -8.0, 1.0, point)

func cross(mixer: Node) -> void:
	reset_steps()
	mixer.stop_group("Footsteps")
	if _floor in ["threshold", "pulse_heart", "orrery", "nim_chamber", "skyway"]:
		mixer.play(&"world_teleport")
	else:
		mixer.play(&"room_transition")

func interact(target: Node2D, accepted: bool, mixer: Node) -> void:
	if not is_instance_valid(target) or SaveManager.is_loading_campaign(): return
	if not accepted:
		mixer.play(&"ui_disabled")
		return
	var kind := String(target.get_script().resource_path).get_file().get_basename()
	var label := String(target.get("interaction_id")).to_lower()
	var event := &""
	var pitch := 1.0
	match kind:
		"door_interactable":
			event = &"world_steel" if _base == "metal" else &"world_door"
			pitch = 1.08 if target.active else 0.82
		"switch_interactable", "pulse_puzzle_control":
			event = &"world_lever" if "lever" in label else &"world_switch"
		"pickup_interactable", "echo_shard": event = &"world_chest"
		"sign_interactable", "archive_record", "investigation_interactable", "evidence", "stillstring_evidence":
			event = &"world_paper"
		"regulator_interactable", "pulse_delay_control", "fracture_control": event = &"world_machine"
		"trial_component": event = &"world_lever" if target.mechanism == 3 else &"world_steel"
		"resonance_pedestal", "stillstring_control", "spotlight_perspective": event = &"world_switch"
		"memory_anchor": event = &"ui_item_use"
		"arrival_gate": event = &"world_gate"
		"interactable", "stateful_interactable", "world_interactable": event = &"interaction"
		_: return # Dialogue, encounters and transitions have their own feedback.
	mixer.play(event, 0.0, pitch, Vector2.INF if event == &"ui_item_use" else target.global_position)

func puzzle(owner: Node2D, effect: StringName, at: Vector2, mixer: Node) -> void:
	if not is_instance_valid(_room) or effect == &"" or SaveManager.is_loading_campaign(): return
	var kind := String(owner.get_script().resource_path).get_file().get_basename()
	var event := &"pulse_hum"
	match kind:
		"stillwater_presentation":
			mixer.play(&"world_water", -4.0, 1.0, owner.to_global(at))
			event = &"world_bridge"
		"trial_structure": event = &"world_gate"
		"stillstring_environment", "resonance_pedestal", "perspective_visual", "pulse_delay_control":
			if effect in [&"holy-cast", &"magic-motes"]: event = &"world_puzzle"
		"interaction_marker":
			if effect == &"star-burst-pickup": event = &"world_chest"
			elif effect == &"holy-cast": event = &"world_secret"
			else: return
		"fracture_control":
			if effect == &"hit-spark": event = &"world_fault"
		"trial_component": return # The replicated interaction already sounds.
	mixer.play(event, 0.0, 1.0, owner.to_global(at))
