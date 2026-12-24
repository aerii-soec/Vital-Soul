extends RefCounted
## Room-local solid bases. Feet and line of sight use the same world layer.
## Never derive collision from alpha, animation, selected memory or elapsed time.
const Prop := preload("res://scripts/art/prop_art.gd")
const Motion := preload("res://scripts/world/prop_motion.gd")
const FOOTPRINTS := {
	"house": Vector2(92, 19), "workshop": Vector2(92, 19), "stall": Vector2(59, 16),
	"bench": Vector2(55, 10), "crates": Vector2(61, 15), "supplies": Vector2(55, 15),
	"basin": Vector2(45, 14), "tree": Vector2(23, 11), "notice": Vector2(30, 9),
	"sign": Vector2(9, 7), "warning_sign": Vector2(14, 7), "lamp": Vector2(9, 7),
	"lamp_warm": Vector2(9, 7), "lamp_weak": Vector2(9, 7), "fence": Vector2(83, 8),
	"ruin_column": Vector2(32, 12), "tablet": Vector2(26, 9), "broken_column": Vector2(50, 10),
	"stone_stack": Vector2(32, 9), "pedestal": Vector2(35, 12), "coupling": Vector2(22, 7),
	"awakened": Vector2(35, 12), "answered": Vector2(35, 12),
	"buttress": Vector2(56, 15), "broken_buttress": Vector2(56, 14),
	"iron_brace": Vector2(69, 9), "scaffold": Vector2(80, 11),
	"analysis_terminal": Vector2(31, 9), "inactive_terminal": Vector2(31, 9),
}

var _room: Node2D
var _bodies: Dictionary = {}
var _clear: Array[Vector2] = []
var _fixed: Array[Rect2] = []


func install(room: Node2D, room_id: StringName) -> void:
	_room = room
	for entry in room.get_node("Entries").get_children():
		if entry.has_method("position_for_slot"):
			for slot in 4:
				_clear.append(room.to_local(entry.position_for_slot(slot)))
	for marker in room.find_children("*", "Marker2D", true, false):
		if marker.get_parent().name != &"Entries":
			_clear.append(room.to_local(marker.global_position))
	for shape: CollisionShape2D in room.find_children("*", "CollisionShape2D", true, false):
		if shape.get_parent() is StaticBody2D and shape.shape and not shape.disabled:
			_fixed.append((room.global_transform.affine_inverse() * shape.global_transform) * shape.shape.get_rect())
	for candidate in room.get_node("Objects").get_children():
		var object := candidate as Interactable
		if not object:
			continue
		var point := room.to_local(object.global_position)
		if object.name == &"SharedTable":
			_solid(object, point - Vector2(0, 38), Vector2(53, 12))
		elif object.name == &"Record" and room_id in [&"AncientApproach", &"OriginHall", &"NimObservation", &"JheromeChamber"]:
			_solid(object, point - Vector2(0, 5), Vector2(38 if room_id == &"JheromeChamber" else 30, 10))
		elif object.name == &"AncientMural":
			_solid(object, point - Vector2(0, 6), Vector2(116, 12))
		elif "discovered_key" in object:
			_solid(object, point - Vector2(0, 4), Vector2(23, 8))
		elif "positions" in object or object.name in [&"Ramp", &"SupportingPin", &"ReleaseMass", &"ReleaseRam", &"Deflector"]:
			_solid(object, point - Vector2(0, 4), Vector2(19, 8))
		elif object.has_method("resolved_binding"):
			# Bridge switches are deck plates. Walkers and the host must be
			# able to cross every segment even when only two are latched.
			if room_id != &"FractureBridge":
				_solid(object, point - Vector2(0, 4), Vector2(26, 8))
		elif "definition" in object and object.definition is InvestigationDefinition:
			_solid(object, point - Vector2(0, 5), Vector2(42, 10))
		elif object.name in [&"MusicBox", &"Luggage", &"Repair", &"Recovery", &"Recorder", &"Terminal"]:
			if not object.has_node("Visual"):
				_solid(object, point - Vector2(0, 4), Vector2(23, 8))
		elif object.name == &"Orchard":
			_solid(object, point + Vector2(-24, -9), Vector2(17, 10))
			_solid(object, point + Vector2(20, -18), Vector2(16, 10))
	for sprite: Sprite2D in room.find_children("*", "Sprite2D", true, false):
		if not sprite.texture:
			continue
		sprite.texture = Prop.texture(sprite.texture)
		_apply(sprite, sprite.texture, sprite.get_rect())
	for sprite: AnimatedSprite2D in room.find_children("*", "AnimatedSprite2D", true, false):
		var frames := sprite.sprite_frames
		if not frames or not frames.resource_path.begins_with(Prop.BASE):
			# A WorldArtVisual owns a local copy so it can replace its frame on reveal.
			if not frames or not ("placeholder" in sprite.get_parent()):
				continue
		else:
			sprite.sprite_frames = Prop.frames(frames)
		if not sprite.sprite_frames.has_animation(sprite.animation) or sprite.sprite_frames.get_frame_count(sprite.animation) == 0:
			continue
		var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
		if tex:
			var corner := sprite.offset - tex.get_size() * 0.5 if sprite.centered else sprite.offset
			_apply(sprite, tex, Rect2(corner, tex.get_size()))
	_landmarks(room_id)


func _apply(sprite: Node2D, tex: Texture2D, area: Rect2) -> void:
	if not tex.resource_path.begins_with(Prop.SET):
		return
	var key := tex.resource_path.get_file().get_basename()
	var path := String(_room.get_path_to(sprite))
	var origin := Vector2(area.get_center().x, area.end.y)
	if key in Motion.ANIMATED and sprite.name != &"Glow" and not path.contains("/Puzzle/"):
		Motion.new().bind(sprite, origin, key)
	# A memory image can fade in around a player. The common physical prop
	# owns its base once in both layers. Pure projections have no mass.
	if path.begins_with("Objects/Memory/") or sprite.name == &"Glow" or path.contains("/HeldBook"):
		return
	var base := _room.to_local(sprite.to_global(origin))
	var owner: Node = sprite
	while owner != _room and not owner is Interactable:
		owner = owner.get_parent()
	if key == "sign" and owner is RoomExit and sprite is Sprite2D:
		sprite.flip_h = base.x < 320
	if key in ["gate", "gate_closed"]:
		if path.contains("/Regulator/"):
			return
		for side in [-1, 1]:
			_solid(owner, base + Vector2(side * 30, -6), Vector2(13, 10))
		return
	if not FOOTPRINTS.has(key) or path.contains("/WornFloor/"):
		return
	var size: Vector2 = FOOTPRINTS[key] * sprite.global_scale.abs()
	if path.ends_with("/Art") and path.contains("/Puzzle/"):
		size = Vector2(18, 7)
	_solid(owner, base - Vector2(0, size.y * 0.5), size)


func _solid(owner: Node2D, center: Vector2, size: Vector2) -> void:
	var box := Rect2((center - size * 0.5).round(), size)
	# Keep authored blockers in charge. This includes gates, repair obstacles
	# and state-driven trial apparatus.
	for prior in _fixed:
		if prior.has_point(center):
			return
	# Leave the original entry slots and cinematic positions free for all party
	# sizes. Choose the larger contiguous side of a base when a marker touches it.
	for point in _clear:
		var area := Rect2(point - Vector2(6, 5), Vector2(12, 10))
		if not box.intersects(area):
			continue
		var best := Rect2()
		for cut: Rect2 in [
				Rect2(box.position, Vector2(area.position.x - box.position.x, box.size.y)),
				Rect2(area.end.x, box.position.y, box.end.x - area.end.x, box.size.y),
				Rect2(box.position, Vector2(box.size.x, area.position.y - box.position.y)),
				Rect2(box.position.x, area.end.y, box.size.x, box.end.y - area.end.y)]:
			if cut.size.x >= 5 and cut.size.y >= 4 and cut.get_area() > best.get_area():
				best = cut
		if not best.has_area():
			return
		box = best
	var body: StaticBody2D = _bodies.get(owner)
	if not body:
		body = StaticBody2D.new()
		body.name = "SceneryBody"
		body.collision_layer = 1
		body.collision_mask = 0
		owner.add_child(body)
		_bodies[owner] = body
	var shape := RectangleShape2D.new()
	shape.size = box.size
	var base := CollisionShape2D.new()
	base.name = "Foot%d" % body.get_child_count()
	base.shape = shape
	base.position = body.to_local(_room.to_global(box.get_center()))
	body.add_child(base)


func _foot(x: float, y: float, width: float, depth: float) -> void:
	_solid(_room, Vector2(x, y - depth * 0.5), Vector2(width, depth))


func _landmarks(room: StringName) -> void:
	# These are the bases of large, hand-drawn pieces in the environment
	# scripts. Leave projected images and overhead ornaments passable.
	match room:
		&"PulseworksLane", &"ConduitGallery", &"RelayApproach", &"SyncCourt":
			_foot(65, 83, 35, 11)
		&"WilsonWorkshop", &"WilsonBasement", &"MaintenanceJunction", &"LegacySoulRelay":
			_foot(550, 85, 68, 12)
			if room in [&"WilsonBasement", &"LegacySoulRelay"]:
				_foot(81, 89, 44, 12)
		&"OldArchive", &"SealedRecord", &"TrialArchive", &"SoulHall":
			_foot(539, 85, 71, 11)
	match room:
		&"ConnectionPath", &"LinkedGardens", &"QuietRelay", &"StillwaterCourt", &"EchoGallery":
			# StillwaterCrossing already has its own banks and bridge blocker.
			_foot(368, 174, 12, 118)
			_foot(368, 304, 12, 90)
		&"SanctuaryApproach", &"Rootway", &"MemoryGarden", &"SoulHall", &"RootSanctuary":
			_foot(60, 106, 48, 17)
			_foot(574, 106, 48, 17)
		&"ResonanceAvenue", &"HarmonyPlaza", &"RoyalSoundworks", &"BeatHall", &"PulseStage":
			for x in [115, 525]:
				_foot(x, 131, 36, 14)
			if room in [&"BeatHall", &"PulseStage"]:
				for x in [208, 432]:
					_foot(x, 130, 36, 10)
		&"GrandFoyer":
			_foot(320, 113, 93, 12)
		# RehearsalHall has its own stage wings and a walkable center aisle.
		&"GrandTheatre", &"PrivateBox":
			_foot(320, 132, 274, 15)
		&"MirrorGallery":
			for x in [112, 224, 416, 528]:
				_foot(x, 175, 31, 9)
		&"DressingHall":
			for x in [240, 400]:
				_foot(x, 126, 44, 11)
		&"IronhornRoad", &"LeverageChamber", &"ImpactCorridor", &"ChampionMemorial", &"RenzCourt", &"TrialArchive", &"FracturesApproach":
			for x in [252, 388]:
				_foot(x, 125, 23, 15)
			if room == &"ChampionMemorial":
				_foot(320, 134, 62, 15)
			elif room == &"FracturesApproach":
				_foot(395, 137, 52, 10)
				_foot(246, 105, 41, 9)
		&"FractureLine", &"EmergencyHub", &"MainRepairRoad", &"StabilizerYard", &"LanceCourt":
			for x in [280, 376]:
				_foot(x, 121, 74, 10)
		&"StillfallBasin", &"DeferredCauseway", &"GravityGarden", &"RestStation", &"QuietGravity", &"YaelHollow", &"DormantNode", &"YhuanApproach":
			for x in [96, 520]:
				_foot(x + 32, 112, 53, 10)
				_foot(x + 16, 304, 10, 8)
			if room in [&"StillfallBasin", &"QuietGravity"]:
				_foot(462, 143, 62, 19)
			elif room == &"RestStation":
				_foot(450, 232, 27, 9)
		&"LastlightDistrict", &"StoppedClockwork", &"EmptyHouse", &"LastMusicBox", &"StillstringWalk", &"HollowStage", &"WaitingPulse":
			for x in [96, 176, 448, 528]:
				_foot(x + 32, 142, 54, 9)
				_foot(x + 15, 132, 9, 8)
			match room:
				&"StoppedClockwork":
					for x in [246, 320, 394]:
						_foot(x, 136, 42, 11)
				&"LastMusicBox":
					_foot(320, 129, 101, 14)
				&"EmptyHouse":
					_foot(320, 148, 94, 14)
				&"StillstringWalk", &"HollowStage", &"WaitingPulse":
					_foot(320, 161, 278, 16)
		&"CreatorsPassage", &"OriginHall", &"NimObservation":
			_foot(450, 202, 56, 10)
			if room == &"CreatorsPassage":
				_foot(170, 202, 56, 10)
