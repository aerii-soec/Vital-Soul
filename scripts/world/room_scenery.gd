extends Node2D
## Static room-specific underpainting. Preserve tile routes, moving scenery,
## scripted transitions and every prop's original local coordinate.
const Art := preload("res://scripts/art/room_art.gd")
const AREA := Rect2(0, 0, 640, 360)

var _floor: Texture2D
var _room: StringName
var _memory: CanvasItem
var _lamps := PackedVector2Array()
var _creek := PackedVector2Array()
var _vertical := false
var _shadows: Array[Rect2] = []


static func surface(room: StringName) -> String:
	match room:
		&"ArrivalWake", &"ArrivalHall":
			return "world/moon_ruin"
		&"PulsewakeExterior", &"HearthbeatRoad":
			return "world/forest_trail"
		&"HearthbeatSquare", &"HearthbeatMarket":
			return "world/town_square"
		&"HearthbeatGate", &"HearthbeatRegulator":
			return "world/service_yard"
		&"PulseworksLane", &"RenzApproach", &"TheatreDistrict":
			return "world/rain"
		&"MaintenanceJunction", &"WilsonWorkshop", &"WilsonBasement":
			return "world/workbench"
		&"RelayApproach", &"ConduitGallery", &"SyncCourt", &"LegacySoulRelay":
			return "world/relay"
		&"ResonanceAvenue", &"HarmonyPlaza", &"RoyalSoundworks", &"BeatHall", &"PulseStage":
			return "world/soundworks"
		&"ConnectionPath", &"StillwaterCrossing", &"QuietRelay", &"StillwaterCourt":
			return "world/willows"
		&"LinkedGardens", &"Rootway", &"RootSanctuary":
			return "world/sacred_oak"
		&"SanctuaryApproach", &"MemoryGarden":
			return "world/memorial"
		&"SoulHall", &"OldArchive", &"SealedRecord", &"TrialArchive":
			return "world/records"
		&"OldQuarter", &"FacelessPlaza", &"EchoGallery", &"VeiledStage":
			return "world/old_quarter"
		&"StanlyApproach", &"IronhornRoad":
			return "world/autumn"
		&"RehearsalHall", &"GrandTheatre":
			return "world/stage"
		&"GrandFoyer", &"DressingHall", &"MirrorGallery", &"PrivateBox":
			return "world/foyer"
		&"LeverageChamber", &"ImpactCorridor", &"ChampionMemorial", &"RenzCourt":
			return "world/portcullis"
		&"FracturesApproach", &"FractureLine", &"EmergencyHub", &"MainRepairRoad", &"StabilizerYard", &"LanceCourt", &"PulseAnalysis":
			return "world/fracture"
		&"FractureBridge", &"ServiceConduit", &"OldScaffold":
			return "world/bridge"
		&"DeferredCauseway", &"GravityGarden", &"YaelHollow", &"DormantNode":
			return "world/gravity"
		&"YaelApproach", &"StillfallBasin", &"RestStation", &"QuietGravity", &"YhuanApproach":
			return "world/stillfall"
		&"LastlightDistrict", &"StoppedClockwork":
			return "world/lastlight"
		&"EmptyHouse", &"LastMusicBox":
			return "world/empty_house"
		&"StillstringWalk", &"HollowStage", &"WaitingPulse":
			return "world/strings"
		&"ArrivalSanctum":
			return "battle/arrival_sanctum"
		&"AncientApproach":
			return "world/skyway"
		&"CreatorsPassage", &"OriginHall":
			return "world/library"
		&"JheromeChamber":
			return "battle/jherome_chamber"
		&"NimObservation":
			return "world/orrery"
		&"NimChamber":
			return "battle/nim_chamber"
		&"VitalThreshold":
			return "world/threshold"
		&"PulseHeart":
			return "battle/pulse_heart"
	return ""


func populate(room: Node2D, id: StringName) -> void:
	var location := surface(id)
	if location.is_empty():
		return
	_room = id
	_floor = load("res://art/environment/%s.png" % location)
	if not _floor:
		return
	texture_filter = TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = -19
	# Keep the authored title as the source for the safe-area HUD and puzzle
	# plaque. Drawing it in world space as well covers the room's focal point.
	for path in ["Floor", "WallVisual", "RoomTitle"]:
		var backdrop := room.get_node_or_null(path) as CanvasItem
		if backdrop:
			backdrop.hide()
	for layer: TileMapLayer in room.find_children("*", "TileMapLayer", true, false):
		# Only replace the old scenery canvases. The underlying tile maps stay
		# available to physics, the editor and route scripts.
		if layer.name == &"WaterChannel":
			_trace_water(layer)
		layer.self_modulate.a = 0.0
	if _room == &"PulseHeart":
		StoryManager.state_changed.connect(_on_story_changed)
	_memory = room.get_node_or_null("Objects/Memory") as CanvasItem
	if _memory:
		_memory.visibility_changed.connect(queue_redraw)
	for sprite: Sprite2D in room.find_children("*", "Sprite2D", true, false):
		if not sprite.texture or not sprite.texture.resource_path.begins_with("res://art/environment/props/"):
			continue
		if not sprite.is_visible_in_tree() or sprite.get_parent().name == &"Memory":
			continue
		var rect := sprite.get_rect()
		var base := to_local(sprite.to_global(Vector2(rect.get_center().x, rect.end.y)))
		var span := clampf(rect.size.x * absf(sprite.global_scale.x) * 1.28, 20.0, 178.0)
		_shadows.append(Rect2(base, Vector2(span, clampf(span * 0.28, 9.0, 30.0))))
		if sprite.texture.resource_path.get_file() == "lamp.png":
			_lamps.append(base)
	queue_redraw()


func _draw() -> void:
	if not _floor:
		return
	var remembered := _memory and _memory.visible
	var tone := Color("e8cac7") if remembered else Color("c6cbed")
	var target := AREA
	# Mirror asymmetric light between adjacent spaces without moving their paths.
	if _room in [&"ArrivalHall", &"HearthbeatRoad", &"HearthbeatMarket",
			&"WilsonWorkshop", &"SyncCourt", &"HarmonyPlaza", &"BeatHall",
			&"StillwaterCrossing", &"QuietRelay", &"MemoryGarden", &"Rootway",
			&"FacelessPlaza", &"DressingHall", &"IronhornRoad", &"ImpactCorridor",
			&"EmergencyHub", &"StabilizerYard", &"OldScaffold", &"QuietGravity",
			&"GravityGarden", &"StoppedClockwork", &"LastMusicBox", &"WaitingPulse"]:
		target.size.x *= -1
	match _room:
		&"AncientApproach":
			_gallery(248)
		&"CreatorsPassage", &"OriginHall":
			_gallery(236)
		&"NimObservation":
			_gallery(227)
		&"VitalThreshold":
			_gallery(224)
		&"ArrivalSanctum":
			draw_texture_rect(_floor, Rect2(0, -122, 640, 482), false)
		&"PulseHeart":
			if StoryManager.get_global("great_pulse_final_state", "") == "dying":
				tone = Color("675e76")
			draw_texture_rect(_floor, Rect2(0, 0, 640, 400), false, tone)
		&"NimChamber", &"JheromeChamber":
			draw_texture_rect(_floor, AREA, false)
		_:
			draw_texture_rect(_floor, target, false, tone)
	draw_texture_rect(Art.EDGE, AREA, false)
	_water()
	for contact in _shadows:
		Art.light(self, contact.position, contact.size.x, contact.size.y, Art.SHADE)
	for at in _lamps:
		Art.light(self, at, 114, 36, Color(0.99, 0.48, 0.16, 0.23))
		Art.light(self, at + Vector2(0, -40), 88, 82, Color(0.98, 0.57, 0.23, 0.20))
	_details()
	if remembered:
		Art.light(self, Vector2(320, 132), 555, 240, Color(1.0, 0.64, 0.29, 0.09))


func _on_story_changed(_revision: int) -> void:
	queue_redraw()


func _gallery(sill: int) -> void:
	# Match the physical wall at y=179 without cropping the path to the exits.
	draw_texture_rect_region(_floor, Rect2(0, 0, 640, 179), Rect2(0, 0, 640, sill))
	draw_texture_rect_region(_floor, Rect2(0, 179, 640, 181), Rect2(0, sill, 640, 360 - sill))


func _trace_water(layer: TileMapLayer) -> void:
	var box := layer.get_used_rect()
	_vertical = box.size.y > box.size.x
	var spans := {}
	for tile in layer.get_used_cells():
		var axis := tile.y if _vertical else tile.x
		var point := to_local(layer.to_global(layer.map_to_local(tile)))
		if not spans.has(axis):
			spans[axis] = Rect2(point, Vector2.ZERO)
		spans[axis] = spans[axis].expand(point)
	var order := spans.keys()
	order.sort()
	for axis in order:
		_creek.append(spans[axis].get_center())


func _water() -> void:
	if _creek.is_empty():
		return
	# Stitch the painted banks along the authored channel, even around bends.
	var across := Vector2.RIGHT if _vertical else Vector2.UP
	var along := Vector2.DOWN if _vertical else Vector2.RIGHT
	var half := across * (28.0 if _vertical else 16.0)
	var ink := Color("8da1b8") if _vertical else Color("8693a8")
	var tile := Rect2(2, 101, 92, 85)
	for i in _creek.size():
		var start := (_creek[i - 1] + _creek[i]) * 0.5 if i > 0 else _creek[i] - along * 8
		var end := (_creek[i] + _creek[i + 1]) * 0.5 if i + 1 < _creek.size() else _creek[i] + along * 8
		var v0 := (i % 4) * 0.25
		var v1 := v0 + 0.25
		if (i / 4) % 2 == 1:
			v0 = 1.0 - v0
			v1 = 1.0 - v1
		var uv := PackedVector2Array()
		for p in [Vector2(0, v0), Vector2(1, v0), Vector2(1, v1), Vector2(0, v1)]:
			uv.append((tile.position + p * tile.size) / Art.RELICS.get_size())
		draw_colored_polygon(PackedVector2Array([start - half, start + half, end + half, end - half]),
				ink, uv, Art.RELICS)
	for idx in [0, _creek.size() - 1]:
		var at := _creek[idx]
		Art.place(self, Art.REEDS, at.x, at.y + 16, 57, 35, ink)


func _details() -> void:
	# Keep large motifs above or below the lanes. Controls and characters
	# always occupy their own original canvases above this layer.
	var dusk := Color("9398bf")
	match _room:
		&"ArrivalWake":
			Art.place(self, Art.WAKE_SEAL, 320, 218, 112, 56, Color("808dabac"))
		&"ArrivalSanctum":
			Art.place(self, Art.SANCTUM_SEAL, 320, 228, 112, 56, Color("a7a7c3a1"))
		&"HearthbeatGate":
			Art.strand(self, Art.Strand.PIPE, Vector2(259, 119), Vector2(581, 119), 20, Color("b8917d"))
			for x in [270, 346, 432, 514, 570]:
				Art.place(self, Art.CLAMP, x, 126, 19, 14)
	match _room:
		&"ArrivalWake", &"ArrivalHall":
			Art.place(self, Art.RUIN, 74, 337, 89, 56, dusk)
			Art.place(self, Art.FLOWERS, 552, 328, 56, 37, dusk)
			if _room == &"ArrivalHall":
				for x in [171, 402]:
					Art.flame(self, x, 69, true)
		&"PulsewakeExterior", &"HearthbeatRoad":
			Art.place(self, Art.LOG, 467, 330, 83, 51, dusk)
			Art.place(self, Art.FLOWERS, 78, 315, 54, 38, dusk)
			if _room == &"PulsewakeExterior":
				Art.strand(self, Art.Strand.PIPE, Vector2(115, 119), Vector2(365, 119), 22, dusk)
				Art.place(self, Art.CLAMP, 298, 129, 23, 19)
			else:
				Art.strand(self, Art.Strand.PIPE, Vector2(350, 253), Vector2(466, 253), 13, dusk)
				Art.shadow(self, 491, 85, 54)
				Art.place(self, Art.ORCHARD, 491, 86, 50, 50, Color("b8b9d6"))
				Art.shadow(self, 535, 76, 54)
				Art.place(self, Art.ORCHARD, 535, 77, -44, 45, dusk)
		&"HearthbeatGate", &"HearthbeatSquare", &"HearthbeatMarket", &"HearthbeatRegulator":
			var x := 390 if _room == &"HearthbeatRegulator" else 97
			Art.place(self, Art.LOG, x, 336, 69, 39, dusk)
			Art.light(self, Vector2(x - 5, 315), 42, 32, Color(Art.HONEY, 0.18))
		&"PulseworksLane", &"ConduitGallery", &"RelayApproach", &"SyncCourt":
			Art.place(self, Art.COIL, 65, 83, 47, 67, dusk)
			Art.light(self, Vector2(65, 56), 84, 86, Color(Art.FROST, 0.18))
		&"WilsonWorkshop", &"WilsonBasement", &"MaintenanceJunction", &"LegacySoulRelay":
			Art.place(self, Art.CONSOLE, 550, 85, 82, 72, dusk)
			if _room == &"WilsonWorkshop" or _room == &"MaintenanceJunction":
				Art.place(self, Art.JOURNALS, 462, 66, 46, 37, dusk)
			else:
				Art.place(self, Art.COIL, 81, 89, 58, 84, dusk)
				Art.light(self, Vector2(81, 54), 135, 120, Art.FROST)
		&"ConnectionPath", &"StillwaterCrossing", &"QuietRelay", &"StillwaterCourt", &"LinkedGardens":
			Art.place(self, Art.FLOWERS, 96, 335, 78, 47, dusk)
			Art.place(self, Art.FLOWERS, 539, 330, -62, 43, dusk)
		&"OldArchive", &"SealedRecord", &"TrialArchive", &"SoulHall":
			Art.place(self, Art.JOURNALS, 98, 331, 62, 48, dusk)
			Art.place(self, Art.DESK, 539, 85, 86, 60, dusk)
			Art.light(self, Vector2(563, 36), 120, 76, Art.HONEY)
		&"OldQuarter", &"FacelessPlaza", &"EchoGallery", &"VeiledStage", &"StanlyApproach":
			for x in [62, 574]:
				Art.flame(self, x, 81, true)
			Art.place(self, Art.MEMORIAL, 499, 333, 46, 50, dusk)
