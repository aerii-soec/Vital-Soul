extends Node2D
## Three pooled sprite projections and three grouped audiences; no AI or physics.
const VISUAL := preload("res://scenes/art/stanly_visual.tscn")
var _copies: Array[Node2D] = []
var _data: Dictionary = {}
var _lights: Array[Vector2] = []
var _rect := Rect2()
var _audience: Dictionary = {}
var _focused := false
func present(data: Dictionary, packet: Dictionary, elapsed: float, rect: Rect2, audience: Dictionary, focused: bool = false) -> void:
	if data.is_empty() and _data.is_empty(): return
	_data = data
	if not data.is_empty(): _data["final"] = String(packet.get("pattern_id","")) == "boss_final_sequence"
	_rect = rect
	_audience = audience
	_focused = focused
	_lights.clear()
	if not data.is_empty(): _lights.assign(AudienceAttention.spotlights_at(packet,elapsed))
	var poses: Array = data.get("poses",[])
	if not poses.is_empty() and _copies.is_empty():
		for index in range(3):
			var actor := VISUAL.instantiate() as Node2D
			actor.modulate = Color(0.85,0.72,1,0.65)
			add_child(actor)
			_copies.append(actor)
	for index in range(_copies.size()):
		var actor := _copies[index]
		actor.visible = index < poses.size() and not bool(audience.get("curtain_call",false))
		if actor.visible:
			actor.position = rect.position + Vector2(poses[index].position) * rect.size / BattleModel.ARENA_SIZE
			actor.scale = Vector2.ONE * minf(0.45,rect.size.y / 190)
	queue_redraw()
func _draw() -> void:
	if _data.is_empty(): return
	var scale_factor := _rect.size.x / 288
	var owners: Array = _audience.get("owners",[])
	for index in range(_lights.size()):
		var point: Vector2 = _rect.position + _lights[index] * scale_factor
		var owned := index < owners.size() and int(owners[index]) > 0
		draw_arc(point,20 * scale_factor,0,TAU,24,Color("8fcbb2") if owned else Color("d8bf82"),2)
		draw_string(ThemeDB.fallback_font,point + Vector2(-4,4),"S",HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color.WHITE)
	var value := int(_audience.get("attention",35))
	var top := _rect.position + Vector2(5,11)
	draw_string(ThemeDB.fallback_font,top,("OVATION %d" if _data.get("final",false) else "ATTENTION %d") % value,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("e5d8b8"))
	for cell in range(5): draw_rect(Rect2(top + Vector2(80 + cell * 6,-7),Vector2(4,5)),Color("d9b977") if value >= (cell + 1) * 20 else Color("4c424f"))
	var fade := 0.8 * (1 - float(_audience.get("curtain_progress",0)))
	var away := bool(_audience.get("look_away",false))
	for group in range(3):
		var watching_soul := not owners.is_empty() and int(owners[group % owners.size()]) > 0
		var direction := -1 if (away and group < int(_audience.get("away_groups",0))) or watching_soul else 1
		for member in range(4):
			var p := _rect.position + Vector2(_rect.size.x - 58 + group * 18 + member * 3,9)
			draw_rect(Rect2(p,Vector2(2,5)),Color(0.6,0.52,0.65,fade))
			draw_line(p,p + Vector2(direction * 2,-2),Color(0.9,0.83,0.7,fade),1)
		if _focused and not watching_soul and not away:
			var origin := _rect.position + Vector2(_rect.size.x - 54 + group * 18,15)
			var target := _rect.position + Vector2(48 + int(_data.get("gaze",0)) * 92,40) * scale_factor
			draw_line(origin,origin + origin.direction_to(target) * 18,Color(0.85,0.7,0.9,fade),1)
