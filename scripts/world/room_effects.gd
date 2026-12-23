extends "res://scripts/ui/pixel_fx.gd"
## Local ambient light between the environment and the interactive objects.
## Positions are in the authored 640 x 360 rooms. Keep paths and labels clear.
const BANKS := [Vector2(96,116), Vector2(181,268), Vector2(441,94), Vector2(551,246)]
const WALLS := [Vector2(76,165), Vector2(165,296), Vector2(474,295), Vector2(563,163)]
const STAGE := [Vector2(111,122), Vector2(217,245), Vector2(427,245), Vector2(529,122)]
const ALTAR := [Vector2(155,178), Vector2(255,125), Vector2(385,125), Vector2(485,178)]

func populate(room: StringName) -> void:
	add_to_group("room_pixel_effects")
	z_index = -1
	var primary := &"dust-motes"
	var accent := &"magic-motes"
	var points := BANKS
	var tint := Color("d0cbf9")
	match room:
		&"HearthbeatMarket", &"HearthbeatRoad", &"HearthbeatSquare", &"HearthbeatGate", &"HearthbeatRegulator":
			primary = &"prayer-motes"
			accent = &"dust-motes"
			tint = Color("ffd392")
		&"WilsonWorkshop", &"WilsonBasement", &"MaintenanceJunction", &"ConduitGallery", &"PulseworksLane", &"SyncCourt", &"LegacySoulRelay", &"RelayApproach":
			points = WALLS
			tint = Color("a2f5ff")
		&"StillwaterCrossing", &"StillwaterCourt", &"ConnectionPath", &"LinkedGardens", &"StillfallBasin":
			primary = &"water-sparkle"
			accent = &"fairy-motes"
			tint = Color("b3fff0")
		&"MemoryGarden", &"RootSanctuary", &"Rootway", &"SanctuaryApproach", &"SoulHall", &"QuietRelay":
			primary = &"fairy-motes"
			accent = &"prayer-motes"
			tint = Color("d6ffcb")
		&"BeatHall", &"HarmonyPlaza", &"PulseStage", &"ResonanceAvenue", &"RoyalSoundworks":
			points = STAGE
			primary = &"music-notes"
			tint = Color("f9bbf1")
		&"TheatreDistrict", &"DressingHall", &"GrandFoyer", &"GrandTheatre", &"MirrorGallery", &"PrivateBox", &"RehearsalHall", &"StanlyApproach", &"VeiledStage":
			points = STAGE
			accent = &"prayer-motes"
			tint = Color("ffbddb")
		&"IronhornRoad", &"ChampionMemorial", &"ImpactCorridor", &"LeverageChamber", &"TrialArchive", &"RenzApproach", &"RenzCourt":
			points = WALLS
			accent = &"rising-embers"
			tint = Color("ffc381")
		&"FracturesApproach", &"FractureLine", &"FractureBridge", &"EmergencyHub", &"MainRepairRoad", &"OldScaffold", &"PulseAnalysis", &"ServiceConduit", &"StabilizerYard", &"LanceCourt":
			points = WALLS
			primary = &"rising-embers"
			accent = &"dust-motes"
			tint = Color("ffae7e")
		&"GravityGarden", &"QuietGravity", &"DormantNode", &"DeferredCauseway", &"YaelHollow", &"YaelApproach":
			primary = &"magic-motes"
			accent = &"fairy-motes"
			tint = Color("d8b6ff")
		&"StillstringWalk", &"WaitingPulse", &"HollowStage", &"LastMusicBox", &"EmptyHouse", &"StoppedClockwork", &"YhuanApproach":
			points = STAGE
			accent = &"music-notes" if room == &"LastMusicBox" else &"magic-motes"
			tint = Color("97c2ee")
		&"AncientApproach", &"CreatorsPassage", &"JheromeChamber", &"OriginHall":
			points = ALTAR
			accent = &"prayer-motes"
			tint = Color("fadba7")
		&"NimChamber", &"NimObservation", &"PulseHeart", &"VitalThreshold":
			points = ALTAR
			primary = &"prayer-motes"
			tint = Color("eddbff")
	var a := PixelSheet.new(primary)
	var b := PixelSheet.new(accent)
	var phase := posmod(room.hash(), 97) * 0.01
	for i in range(points.size()):
		var sheet := a if i == 0 or i == 3 else b
		play_sheet(sheet, points[i], 1.0, Color(tint, 0.52), true, phase + i * 0.43)
