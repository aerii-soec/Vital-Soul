@tool
extends Node2D
## Quiet Veyra materials, grounded shadows and intentional suspended fragments.
@export_enum("Basin","Causeway","Garden","Rest","Quiet","Hollow","Node","Boundary") var kind: int = 0
const STONE := preload("res://art/environment/tilesets/chapter4/slate.png")
const DECK := preload("res://art/environment/props/chapter4/bridge_deck.png")
const LAMP := preload("res://art/environment/props/v3/lamp.png")
const BENCH := preload("res://art/environment/props/v3/bench.png")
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
	# Native-size texture regions avoid filtering/atlas bleed and oversized props.
	for y in range(48,304,16):
		for x in range(32,608,16):
			var path := y >= 192 and y < 256 or x >= 288 and x < 352
			var shade := Color("85819b") if path else Color("55586e")
			draw_texture_rect_region(STONE,Rect2(x,y,16,16),Rect2((x / 16 % 2) * 16,(y / 16 % 2) * 16,16,16),shade)
	for x in [96,520]:
		draw_texture(BENCH,Vector2(x,82),Color("9e96b5"))
		var glow := 0.65 + sin(clock * 0.22) * 0.15
		draw_texture(LAMP,Vector2(x + 6,246),Color(glow,glow,glow + 0.1))
	# Moss, drooping shoots and suspended stones stay away from the central path.
	for i in range(10):
		var at := Vector2(60 + i * 55,111 + (i % 2) * 28)
		draw_ellipse_shadow(at + Vector2(0,18),Vector2(10,3))
		var lift := 5 + roundf(sin(clock * 0.13 + i) * 2)
		draw_texture_rect_region(STONE,Rect2(at - Vector2(8,lift),Vector2(16,12)),Rect2(0,0,16,12),Color("88819b"))
		draw_line(at + Vector2(0,5),at + Vector2(0,11),Color("8d7ba6"),1)
		for leaf in [-1,1]: draw_line(at + Vector2(15,10),at + Vector2(15 + leaf * 5,14),Color("6c8b89"),1)
	# Slow waterfall ribbons are local distortions rather than an outer-space sky.
	if kind in [0,4]:
		for x in range(454,477,5):
			draw_line(Vector2(x,58),Vector2(x,143),Color("627b91"),2)
			for i in range(3): draw_rect(Rect2(x,63 + (i * 23 + clock / 3) % 75,2,5),Color("a2b9c5"))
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
			draw_arc(Vector2(x,105),13,0.7,5.7,16,Color("afa0d0"),2)
			draw_rect(Rect2(x + 20,101,3,3),Color("b6a7d2"))
	var label: String = ["STABLE","UNSTABLE - RESPONSE DELAY","CRITICAL - DORMANT"][state]
	draw_string(ThemeDB.fallback_font,Vector2(202,335),label,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("aba2c0"))
func draw_ellipse_shadow(at: Vector2, extent: Vector2) -> void:
	var points := PackedVector2Array()
	for i in range(12): points.append(at + Vector2.from_angle(i * TAU / 12) * extent)
	draw_colored_polygon(points,Color(0.06,0.06,0.1,0.55))
