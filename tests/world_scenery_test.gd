extends SceneTree
## Exercise the real room registry, player body and Interactor with offline physics.
## Run with --headless --audio-driver Dummy --fixed-fps 60 -s res://tests/world_scenery_test.gd

var failures := 0
var entries := 0
var objects := 0
var solid_count := 0
var room_count := 0
var layers := 0
var _actor: CharacterBody2D
var _query := PhysicsShapeQueryParameters2D.new()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", message)


func _free_at(point: Vector2) -> bool:
	_query.transform = Transform2D(0.0, point)
	return _actor.get_world_2d().direct_space_state.intersect_shape(_query, 1).is_empty()


func _crossing(room: Node) -> void:
	var deck: Node2D = room.get_node("GardenPresentation")
	var water: Node2D = room._fx.get_node("Weather")
	_check(water.z_index < deck.z_index and not water.z_as_relative, "Koi drawn over the deck")
	var start := Transform2D(0.0, Vector2(336, 194))
	for open in [false, true, false]:
		root.get_node("StoryManager").set_global(deck.bridge_flag, open)
		await physics_frame
		await physics_frame
		_check(_free_at(deck.bridge_position) == open, "Crossing blocker disagrees with artwork")
		_check(_actor.test_move(start, Vector2(64, 0)) != open, "Crossing motion open=%s" % open)
		for y in [152, 228]:
			_check(_actor.test_move(Transform2D(0.0, Vector2(336, y)), Vector2(64, 0)), "Open bank %d" % y)


func _rehearsal_stage(room: Node) -> void:
	# A free interaction point alone can be stranded behind the stage lip.
	var reflector: Node2D = room.get_node("Objects/Reflector")
	var turn := Vector2(320, 245)
	var stop := Vector2(320, 112)
	for entry in [&"west_entry", &"east_entry"]:
		var start: Vector2 = room.get_entry_position(entry, 0)
		_check(not _actor.test_move(Transform2D(0.0, start), turn - start), "Blocked hall approach from " + entry)
	_check(not _actor.test_move(Transform2D(0.0, turn), stop - turn), "Stage blocks the upper reflector")
	for x in [220, 420]:
		_check(_actor.test_move(Transform2D(0.0, Vector2(x, 139)), Vector2.UP * 35), "Missing stage wing %d" % x)
	_actor.global_position = stop
	_actor.last_facing_direction = Vector2.UP
	_actor._update_facing_visuals()
	await physics_frame
	await physics_frame
	var interactor := _actor.get_node("Interactor")
	interactor.refresh_target()
	_check(interactor.current_target == reflector and interactor.can_reach(reflector), "Upper reflector out of reach")


func _approach(target: Node2D) -> bool:
	var interactor := _actor.get_node("Interactor")
	for distance in [22, 15, 28]:
		if target.interaction_radius < distance:
			continue
		for direction in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2(0.6, 0.8), Vector2(-0.6, 0.8)]:
			var point: Vector2 = target.global_position + direction * distance
			if not Rect2(41, 60, 559, 241).has_point(point) or not _free_at(point):
				continue
			_actor.global_position = point
			_actor.last_facing_direction = -direction
			_actor._update_facing_visuals()
			interactor.current_target = null
			await physics_frame
			await physics_frame
			interactor.refresh_target()
			if interactor.current_target == target and interactor.can_reach(target):
				return true
	return false


func _interactions(room: Node) -> void:
	var memory := room.get_node_or_null("Objects/Memory")
	for active in ([false, true] if memory else [false]):
		if memory:
			root.get_node("StoryManager").set_global("masks_memory_active", active)
			await physics_frame
			await physics_frame
			layers += 1
		if room.room_id == &"RehearsalHall":
			await _rehearsal_stage(room)
		for id in room._interactables:
			var target: Node2D = room.get_interactable(id)
			if not target.is_visible_in_tree() or not target.enabled:
				continue
			var reached := await _approach(target)
			_check(reached, "%s/%s memory=%s cannot be selected" % [room.room_id, id, active])
			objects += 1
	if memory:
		root.get_node("StoryManager").set_global("masks_memory_active", false)


static func catalog() -> Array:
	# Read the registry without instantiating the entire offline HUD and arcs.
	var scene: PackedScene = load("res://scenes/world/arrival_world.tscn")
	var state := scene.get_state()
	for prop in state.get_node_property_count(0):
		if state.get_node_property_name(0, prop) == &"room_definitions":
			return state.get_node_property_value(0, prop)
	return []


func _run() -> void:
	root.get_node("AudioManager")._ending = "scenery_test"
	root.get_node("StoryManager").reset_campaign()
	_actor = load("res://scenes/player/player.tscn").instantiate()
	_actor.external_movement_driver = true
	root.add_child(_actor)
	_query.shape = _actor.get_node("CollisionShape2D").shape
	_query.exclude = [_actor.get_rid()]
	_query.collision_mask = _actor.collision_mask
	for definition in catalog():
		if definition.room_id in [&"TestRoom", &"Hall", &"Lookout"]:
			continue
		var room: Node = definition.scene.instantiate()
		root.add_child(room)
		await physics_frame
		await physics_frame
		_check(room._fx.get_node("Scenery")._floor != null, "%s floor" % definition.room_id)
		var title := room.get_node_or_null("RoomTitle") as Label
		if title:
			_check(not title.visible and not title.text.is_empty(), "%s duplicated or missing title" % room.room_id)
		for entry in room.get_node("Entries").get_children():
			for slot in 4:
				var pos: Vector2 = room.get_entry_position(entry.name, slot)
				_check(_free_at(pos), "%s/%s slot %d at %s blocked" % [definition.room_id, entry.name, slot, pos])
				entries += 1
		for shape in room.find_children("*", "CollisionShape2D", true, false):
			if shape.get_parent().name == &"SceneryBody":
				_check(not _free_at(shape.global_position), "%s inactive base %s" % [room.room_id, shape.get_path()])
				solid_count += 1
		if room.room_id in [&"ConnectionPath", &"LinkedGardens", &"QuietRelay", &"StillwaterCourt", &"EchoGallery"]:
			for y in [152, 228]:
				_check(not _free_at(Vector2(368, y)), "%s bank %d" % [room.room_id, y])
			for x in range(345, 390, 4):
				_check(_free_at(Vector2(x, 194)), "%s blocked crossing %d" % [room.room_id, x])
		await _interactions(room)
		if room.room_id == &"StillwaterCrossing":
			await _crossing(room)
		room_count += 1
		room.queue_free()
		await physics_frame
	_check(room_count >= 87 and solid_count > 0, "Incomplete room registry")
	_actor.queue_free()
	await process_frame
	await process_frame
	print("%s %d rooms, %d spawns, %d solid bases, %d interaction checks, %d memory states, %d failures" %
			["PASS" if not failures else "FAIL", room_count, entries, solid_count, objects, layers, failures])
	quit(1 if failures else 0)
