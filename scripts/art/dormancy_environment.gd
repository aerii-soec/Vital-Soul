@tool
extends "res://scripts/art/ambient_canvas.gd"
const Art := preload("res://scripts/art/room_art.gd")
## Quiet Veyra materials, grounded shadows and intentional suspended fragments.
@export_enum("Basin","Causeway","Garden","Rest","Quiet","Hollow","Node","Boundary") var kind: int = 0
const DECK := preload("res://art/environment/props/midnight/chapter4/bridge_deck.png")
const LAMP := preload("res://art/environment/props/midnight/v3/lamp.png")
const BENCH := preload("res://art/environment/props/midnight/v3/bench.png")
var _effect := 0
var _departure := PackedVector2Array()
var _arrival := PackedVector2Array()
var _elapsed := PackedInt32Array()


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		StoryManager.state_changed.connect(_motion_changed)
		_motion_changed()


func _process(delta: float) -> void:
	var previous := phase
	super._process(delta)
	if previous != phase:
		for i in _elapsed.size():
			_elapsed[i] = mini(4, _elapsed[i] + 1)


func pulse(level: int) -> void:
	_effect = level
	queue_redraw()
func value(key: String, fallback: Variant) -> Variant:
	return fallback if Engine.is_editor_hint() else StoryManager.get_global(key,fallback)
func _draw() -> void:
	var clock := phase
	var state := clampi(int(value("yael_fracture_state", 0)), 0, 2)
	for x in [96,520]:
		draw_texture(BENCH,Vector2(x,82),Color("9e96b5"))
		var glow := 0.65 + sin(clock * PI / 16.0) * 0.15
		draw_texture(LAMP,Vector2(x + 6,246),Color(glow,glow,glow + 0.1))
		Art.light(self, Vector2(x + 17, 256), 90, 82, Color(0.8, 0.52, 0.98, glow * 0.42))
	# Levitation and the falls are cosmetic. Only the host moves the docks.
	for i in 6:
		var x := 67 + i * 101
		if kind in [1, 2, 3, 5] and i in [2, 3]:
			continue
		var y := 91 + i % 3 * 15
		var lift := 8 + roundi(sin(clock * PI / 24.0 + i) * 3)
		var extent := 35 + i * 7 % 11
		Art.shadow(self, x, y + 4, extent + 4, 9)
		Art.place(self, Art.ISLAND, x, y - lift, extent, extent, Color("dfd9ff"))
	if kind in [0, 4]:
		Art.place(self, Art.WATERFALL, 462, 146, 73, 95, Color("9d9ace"))
		Art.light(self, Vector2(465, 135), 93, 28, Art.FROST)
		for i in range(3):
			Art.light(self, Vector2(464 + 4 * (i - 1), 101 + (i * 13 + clock / 3) % 34),
				5, 11, Color(0.83, 0.94, 1.0, 0.62))
	if kind in [1, 2]:
		_draw_docks()
	elif kind == 3:
		var charge := clampi(int(value("yael_rest_power", 0)), 0, 12)
		for i in 12:
			var x := 199 + i * 15
			var tint := Color("5c5784") if i >= charge else Color("bdfbff")
			Art.place(self, Art.CRYSTAL, x, 231, 14, 16, tint)
			if i < charge:
				Art.light(self, Vector2(x, 223), 19, 21, Color(Art.FROST, 0.52))
		Art.plaque(self, "Route power %d / 12" % charge, Vector2(285, 248), Color("e4e1ff"))
		Art.place(self, Art.STAR_LAMP, 450, 233, 42, 58, Color.WHITE if charge == 12 else Color("8179af"))
		Art.light(self, Vector2(450, 205), 101, 81, Color(Art.HONEY, charge * 0.042))
	if kind in [5, 6]:
		for x in [242, 397]:
			Art.light(self, Vector2(x, 99), 61, 84, Color(0.68, 0.42, 1.0, 0.31))
			Art.place(self, Art.MOON, x, 120, 25 if x < 320 else -25, 43)
	var label: String = ["Stable", "Unstable / Delayed", "Critical / Dormant"][state]
	var tint: Color = [Color("aee9df"), Color("ffcb6e"), Color("e1b7ff")][state]
	if kind in [1, 2, 3] and value("yael_puzzle_%d_complete" % kind, false):
		label += " / Route restored"
	Art.plaque(self, label, Vector2(325, 32), tint, state != 0)


func _destination(i: int, docked: bool) -> Vector2:
	var anchor := Vector2(210 + i * 72, 228)
	if docked:
		return anchor
	if kind == 1:
		return anchor - Vector2(0, 29)
	var dir := clampi(int(value("yael_gravity_direction", 0)), 0, 3)
	var offsets := [Vector2(0, 42), Vector2(-25, -28), Vector2(0, -38), Vector2(25, -28)]
	return anchor + offsets[dir]


func _motion_changed(_revision := 0) -> void:
	if kind in [1, 2]:
		var mask := int(value("yael_platform_mask" if kind == 1 else "yael_gravity_docked", 0))
		for i in 4:
			var destination := _destination(i, bool(mask & (1 << i)))
			if _arrival.size() <= i:
				_arrival.append(destination)
				_departure.append(destination)
				_elapsed.append(5)
			elif _arrival[i] != destination:
				_departure[i] = _arrival[i]
				_arrival[i] = destination
				_elapsed[i] = 0
	queue_redraw()


func _draw_docks() -> void:
	var mask := int(value("yael_platform_mask" if kind == 1 else "yael_gravity_docked", 0))
	for i in 4:
		var docked := bool(mask & (1 << i))
		var seat := _destination(i, true)
		var p := _destination(i, docked)
		if _arrival.size() > i:
			p = _departure[i].lerp(_arrival[i], smoothstep(0, 1, _elapsed[i] / 4.0)).round()
		if not docked:
			p.y += roundf(2.5 * sin(phase * PI / 12.0 + i))
		Art.shadow(self, seat.x, seat.y + 1, 65, 16)
		Art.place(self, Art.RUNES, seat.x, seat.y + 13, 58, 30, Color("b7b3d6"))
		if kind == 1:
			draw_texture_rect(DECK, Rect2(p.x - 30, p.y - 11, 60, 22), false,
					Color("f2ddc0") if docked else Color("b0a5cd"))
		else:
			Art.place(self, Art.FRAGMENT, p.x, p.y + 12, 51, 32, Color.WHITE if docked else Color("b0acdd"))
		if docked:
			Art.light(self, p, 60, 36, Color(0.21, 0.87, 0.90, 0.4))
			Art.place(self, Art.CRYSTAL, p.x, p.y + 6, 14, 15)
		var mark: String = str(i + 1) if kind == 1 else ["Down", "Left", "Up", "Right"][i]
		Art.plaque(self, mark, seat + Vector2(0, 25 if kind == 1 else 67), MidnightUI.MINT if docked else MidnightUI.PAPER, docked)
