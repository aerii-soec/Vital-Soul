@tool
extends Node2D
const Art := preload("res://scripts/art/room_art.gd")
## Quiet Veyra materials, grounded shadows and intentional suspended fragments.
@export_enum("Basin","Causeway","Garden","Rest","Quiet","Hollow","Node","Boundary") var kind: int = 0
const DECK := preload("res://art/environment/props/midnight/chapter4/bridge_deck.png")
const LAMP := preload("res://art/environment/props/midnight/v3/lamp.png")
const BENCH := preload("res://art/environment/props/midnight/v3/bench.png")
var _effect := 0
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(func(_revision: int) -> void: queue_redraw())
func pulse(level: int) -> void:
	_effect = level
	queue_redraw()
func value(key: String, fallback: Variant) -> Variant:
	return fallback if Engine.is_editor_hint() else StoryManager.get_global(key,fallback)
func _draw() -> void:
	var clock := int(value("yael_dormant_clock",0))
	var state := int(value("yael_fracture_state",0))
	for x in [96,520]:
		draw_texture(BENCH,Vector2(x,82),Color("9e96b5"))
		var glow := 0.65 + sin(clock * 0.22) * 0.15
		draw_texture(LAMP,Vector2(x + 6,246),Color(glow,glow,glow + 0.1))
		Art.light(self, Vector2(x + 17, 256), 90, 82, Color(0.8, 0.52, 0.98, glow * 0.42))
	# The Stone's levitation and the waterfall both follow the dormant clock.
	for i in 6:
		var x := 67 + i * 101
		if kind in [1, 2, 3, 5] and i in [2, 3]:
			continue
		var y := 91 + i % 3 * 15
		var lift := 8 + roundi(sin(clock * 0.13 + i) * 3)
		var extent := 18 + i * 7 % 11
		Art.shadow(self, x, y + 4, extent + 4, 9)
		Art.place(self, Art.ISLAND, x, y - lift, extent, extent, Color("cac1f4"))
	if kind in [0, 4]:
		Art.place(self, Art.WATERFALL, 462, 146, 73, 95, Color("9d9ace"))
		Art.light(self, Vector2(465, 135), 93, 28, Art.FROST)
		for i in range(3):
			Art.light(self, Vector2(464 + 4 * (i - 1), 101 + (i * 13 + clock / 3) % 34),
				5, 11, Color(0.83, 0.94, 1.0, 0.62))
	if kind == 1:
		var mask := int(value("yael_platform_mask",0))
		for i in range(4):
			var docked := bool(mask & (1 << i))
			var at := Vector2(190 + i * 60,190 if docked else 157)
			draw_ellipse_shadow(Vector2(at.x + 28,231),Vector2(25,5))
			draw_texture(DECK,at,Color("a0a1b9"))
			draw_rect(Rect2(190 + i * 60,190,59,40),Color("9fbed3"),false,1)
			draw_string(ThemeDB.fallback_font,at + Vector2(25,17),str(i + 1),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
	if kind == 2:
		var mask := int(value("yael_gravity_docked",0))
		var direction := int(value("yael_gravity_direction",0))
		for i in range(4):
			var docked := bool(mask & (1 << i))
			var anchor := Vector2(207 + i * 56,212)
			var at: Vector2 = anchor if docked else anchor + [Vector2(0,32),Vector2(-20,-34),Vector2(0,-55),Vector2(20,-34)][direction]
			draw_ellipse_shadow(anchor + Vector2(20,21),Vector2(21,4))
			draw_texture_rect_region(DECK,Rect2(at,Vector2(52,32)),Rect2(0,0,52,32),Color("aaa1c6"))
			draw_rect(Rect2(anchor,Vector2(52,32)),Color("8f91b8"),false,1)
	if kind == 3:
		draw_string(ThemeDB.fallback_font,Vector2(205,282),"RESTORED ROUTE: %d / 12" % int(value("yael_rest_power",0)),HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("bdb3ce"))
	if kind in [5,6]:
		for x in [242,397]:
			Art.light(self, Vector2(x, 99), 61, 84, Color(0.68, 0.42, 1.0, 0.31))
			Art.place(self, Art.MOON, x, 120, 25 if x < 320 else -25, 43)
	var label: String = ["STABLE","UNSTABLE - RESPONSE DELAY","CRITICAL - DORMANT"][state]
	draw_string(ThemeDB.fallback_font,Vector2(202,335),label,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("aba2c0"))
func draw_ellipse_shadow(at: Vector2, extent: Vector2) -> void:
	Art.shadow(self, at.x, at.y, extent.x * 2.5, extent.y * 3.0)
