extends Node2D
## Local, low-frequency detail layer. The static floor and all rigid geometry
## remain cached while small atmospheric regions advance at ten frames per second.
const WEATHER := preload("res://art/environment/world/weather.png")
const Art := preload("res://scripts/art/room_art.gd")
const Motion := preload("res://scripts/world/prop_motion.gd")
const GARDENS := ["forest_trail", "service_yard", "rain", "autumn", "memorial", "sacred_oak", "willows"]
const HIGH_ROOMS := ["skyway", "orrery", "library", "nim_chamber", "jherome_chamber", "threshold", "moon_ruin", "arrival_sanctum"]
const COLD := ["gravity", "stillfall", "lastlight", "empty_house", "strings", "old_quarter", "records"]
const MOTH_WIDTH := [13, 11, 6, 11]
const KOI_WIDTH := [11, 9, 10, 9]
const MOTH_LAMPS := {
	&"HearthbeatRoad": Vector2(350, 128), &"HearthbeatGate": Vector2(455, 137),
	&"GrandFoyer": Vector2(104, 95), &"PrivateBox": Vector2(104, 95),
	&"FractureLine": Vector2(145, 223), &"FractureBridge": Vector2(145, 223),
	&"EmptyHouse": Vector2(110, 81), &"StillfallBasin": Vector2(113, 257),
}
var _surface: String
var _room: StringName
var _creek: PackedVector2Array
var _tick := 0
var _time := 0.0


func populate(room: StringName, path: String, creek: PackedVector2Array) -> void:
	name = "Weather"
	_surface = path.get_file().get_basename()
	_room = room
	_creek = creek
	if not creek.is_empty():
		# Above the water (-19), below the actual Stillwater deck (-12).
		# The planks now occlude the fish only while the bridge is present.
		z_as_relative = false
		z_index = -13
	_tick = posmod(room.hash(), 150)
	visibility_changed.connect(_visible)
	_visible()


func _visible() -> void:
	set_process(is_visible_in_tree())


func _process(delta: float) -> void:
	_time += delta
	if _time >= 0.1:
		var steps := floori(_time * 10.0)
		_tick = (_tick + steps) % 14400
		_time -= steps * 0.1
		queue_redraw()


func _detail(index: int, area: Rect2, color: Color) -> void:
	draw_texture_rect_region(WEATHER, area, Rect2((index % 2) * 224, (index / 2) * 112, 224, 112), color)


func _draw() -> void:
	var swell := sin(_tick * TAU / 72.0)
	var flicker := sin(_tick * TAU / 20.0) * 0.046 + sin(_tick * TAU / 9.0) * 0.033
	if _surface in GARDENS or _surface in COLD:
		if _room == &"HearthbeatRoad":
			Motion.leaves(self, Vector2(469, 45), _tick, 49)
			Motion.leaves(self, Vector2(538, 49), _tick + 19, 34)
		var fog := Color(0.54, 0.69, 1.0, 0.15 if _surface in COLD else 0.09)
		for i in 2:
			var x := (_tick + i * 432) % 864 - 224
			_detail(0, Rect2(x, 236 + i * 47, 224, 36), fog)
		if _surface in GARDENS:
			var wind := _tick % 510 * 2 - 190
			_detail(1, Rect2(wind, 61 + roundf(swell * 6), 154, 54), Color(0.88, 0.89, 1, 0.67))
			Motion.leaves(self, Vector2(488, 66), _tick + 12, 61)
	elif _surface in HIGH_ROOMS:
		_detail(3, Rect2(345, -9, 287, 208), Color(0.72, 0.79, 1, 0.13 + swell * 0.06))
	elif _surface in ["soundworks", "stage", "foyer"]:
		for i in 2:
			var tint := Color("f49c71") if _surface != "soundworks" else Color("ee53c4") if i == 0 else Color("4fcbf8")
			var x := 132 + 377 * i + roundi(swell * 8)
			_detail(2, Rect2(x - 74, 134, 148, 56), Color(tint, 0.13 + flicker))
	elif _surface in ["relay", "workbench", "fracture", "portcullis", "bridge"]:
		for i in 2:
			var at := Vector2(147 + i * 342, 64)
			var color := Art.FROST if _surface == "workbench" and i == 1 else Art.HONEY
			Art.light(self, at, 133, 96, Color(color, 0.12 + flicker))
			if _surface == "portcullis":
				Motion.frame(self, 3, _tick + i, Vector2(206 + i * 228, 81), Vector2(12, 21))
	else:
		var color := Art.HONEY if _surface == "town_square" else Art.FROST
		var intensity := 0.15 + flicker
		if _room == &"PulseHeart" and StoryManager.get_global("great_pulse_final_state", "") == "dying":
			intensity = 0.02
		for x in [90, 550]:
			_detail(2, Rect2(x - 52, 84, 105, 73), Color(color, intensity))
	if not _creek.is_empty():
		if _creek.size() >= 6 and _room in [&"StillwaterCrossing", &"StillwaterCourt", &"LinkedGardens", &"ConnectionPath", &"QuietRelay", &"HearthbeatRoad"]:
			_swim()
		for i in 3:
			var slot := (_tick + i * 20) % 60
			var p := float(slot) * (_creek.size() - 1) / 60.0
			var at := _creek[floori(p)].lerp(_creek[ceili(p)], fmod(p, 1.0)).round()
			_detail(2, Rect2(at - Vector2(11, 5), Vector2(22, 10)), Color(0.72, 0.89, 1.0, 0.78))
			Motion.ripple(self, at, slot + 8 * i, 0.61)
	if _room in [&"QuietGravity", &"StillfallBasin"]:
		Motion.ripple(self, Vector2(466, 135), _tick, 0.77)
	if MOTH_LAMPS.has(_room):
		var a := _tick * TAU / 41.0
		var wing := _tick % 4
		var lamp: Vector2 = MOTH_LAMPS[_room]
		var perch := lamp + Vector2(cos(a) * 20, sin(a * 2) * 9 - 8 + sin(a * 3) * 4)
		Art.turn(self, Art.MOTH + wing, perch, cos(a * 2.0) * 0.51,
				MOTH_WIDTH[wing], 8, Color(1, 0.87, 0.73, 0.87))
	if _room == &"HearthbeatGate":
		Art.turn(self, Art.VALVE, Vector2(514, 119), PI / 5, 17, 17)
	elif _room in [&"ArrivalWake", &"ArrivalSanctum"]:
		var y := 190 if _room == &"ArrivalWake" else 200
		Art.light(self, Vector2(320, y), 105, 43, Color(Art.FROST, 0.14 + 0.08 * swell))


func _swim() -> void:
	# Use the actual channel centreline. The return arc turns within the wet
	# part of the bank. Only the bridge passes over the fish.
	var a := _tick * TAU / 156.0
	var n := _creek.size() - 1
	var cursor := 1.0 + (n - 2.0) * (0.5 - cos(a) * 0.5)
	var i := floori(cursor)
	var axis := (_creek[i + 1] - _creek[i - 1]).normalized()
	var across := Vector2(-axis.y, axis.x)
	var at := _creek[i].lerp(_creek[i + 1], cursor - i) + across * sin(a) * 3
	var direction := axis * sin(a) + across * cos(a) * 0.22
	var pose := (_tick / 2) % 4
	Art.turn(self, Art.KOI + pose, at, direction.angle() + PI / 2.0,
			KOI_WIDTH[pose], 17, Color(0.92, 0.87, 1, 0.74))
