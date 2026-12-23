@tool
extends Node2D
@export_enum("Road","Bridge","Hub","Main","Service","Walkway","Stabilizer","Court","Analysis","Yael") var kind: int = 0
const DECK := preload("res://art/environment/props/chapter4/bridge_deck.png")
const BRACE := preload("res://art/environment/props/chapter4/iron_brace.png")
const CONDUIT := preload("res://art/environment/props/chapter4/conduit.png")
const SLATE := preload("res://art/environment/tilesets/chapter4/slate.png")
var _effect := 0
func _ready() -> void:
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(_changed)
func _changed(_revision: int) -> void: queue_redraw()
func pulse(level: int) -> void:
	_effect = level
	queue_redraw()
func _value(key: String, fallback: Variant) -> Variant:
	return fallback if Engine.is_editor_hint() else StoryManager.get_global(key,fallback)
func _draw() -> void:
	var state := int(_value("lance_fracture_state",0))
	var heat := Color("e48a55") if state > 0 or _effect > 0 else Color("8ca8af")
	# Stone edging follows the existing room wall footprint exactly.
	for x in range(20,620,16):
		var width := mini(16,620 - x)
		draw_texture_rect_region(SLATE,Rect2(x,40,width,16),Rect2(0,0,width,16),Color("b1a7a2"))
		draw_texture_rect_region(SLATE,Rect2(x,304,width,16),Rect2(16,16,width,16),Color("837c7c"))
	for y in range(56,304,16):
		var height := mini(16,304 - y)
		for x in [20,604]: draw_texture_rect_region(SLATE,Rect2(x,y,16,height),Rect2(0,16,16,height),Color("a19996"))
	# Repeated repairs sit at the perimeter, leaving interactions and floor paths clear.
	if kind in [0,2,3,6,7]:
		for x in [240,336]: draw_texture(BRACE,Vector2(x,57))
	if kind in [2,4,6,8]:
		for x in range(192,448,64): draw_texture(CONDUIT,Vector2(x,257))
	if state > 0 or _effect > 0:
		for x in [174,444]:
			draw_polyline(PackedVector2Array([Vector2(x,117),Vector2(x + 7,128),Vector2(x + 4,137),Vector2(x + 12,146)]),heat,1)
	if kind == 1:
		var mask := int(_value("lance_bridge_anchors",0))
		for index in range(4):
			var held := bool(mask & (1 << index))
			var at := Vector2(190 + index * 60,174)
			draw_rect(Rect2(at,Vector2(59,52)),Color("29242a") if state != 2 or held else Color("13151e"))
			if state != 2 or held: draw_texture(DECK,at)
			draw_rect(Rect2(at,Vector2(59,52)),Color("9fcec4") if held else heat,false,2)
	if kind == 6:
		draw_string(ThemeDB.fallback_font,Vector2(172,335),"%s | HOLD THE LINE %d / 150" % [["STABLE","WARNING","CRITICAL"][state],int(_value("lance_hold_progress",0))],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("d5cdbd"))
	if kind == 7:
		draw_texture(BRACE,Vector2(280,115))
		var secured := bool(_value("lance_met",false))
		draw_line(Vector2(300,124),Vector2(324 if secured else 346,192),heat,5)
	if kind == 9:
		draw_string(ThemeDB.fallback_font,Vector2(247,144),"REMOTE SIGNAL: WEAK",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("879da8"))
	if not Engine.is_editor_hint() and kind != 6: draw_string(ThemeDB.fallback_font,Vector2(234,335),["STABLE","UNSTABLE - WARNING","CRITICAL - FRACTURE"][state],HORIZONTAL_ALIGNMENT_LEFT,-1,11,heat)
