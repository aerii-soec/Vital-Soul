extends Node2D
## One reusable art actor and five deterministic obstacle markers; no debris physics.
const VISUAL := preload("res://scenes/art/renz_visual.tscn")
var _actor: Node2D
var _info: Dictionary = {}
var _packet: Dictionary = {}
var _state: Dictionary = {}
var _rect := Rect2()
var _elapsed := 0.0
func present(info: Dictionary, packet: Dictionary, elapsed: float, rect: Rect2, state: Dictionary) -> void:
	if info.is_empty() and _info.is_empty(): return
	_info = info
	_packet = packet
	_state = state
	_rect = rect
	_elapsed = elapsed
	if _actor == null and not info.is_empty():
		_actor = VISUAL.instantiate() as Node2D
		add_child(_actor)
	if _actor != null:
		_actor.visible = not info.is_empty()
		if _actor.visible:
			_actor.position = rect.position + Vector2(info.get("position",Vector2(144,18))).clamp(Vector2(8,18),Vector2(280,104)) * rect.size / BattleModel.ARENA_SIZE
			_actor.scale = Vector2.ONE * minf(0.5,rect.size.y / 180.0)
			_actor.present_momentum(bool(state.get("staggered",false)),int(state.get("momentum",35)))
			_actor.present_intro(bool(info.get("warning",false)))
	queue_redraw()
func _draw() -> void:
	if _info.is_empty(): return
	var factor := _rect.size.x / 288
	var value := int(_state.get("momentum",35))
	draw_string(ThemeDB.fallback_font,_rect.position + Vector2(5,11),"MOMENTUM %d%s" % [value," / STAGGER" if _state.get("staggered",false) else ""],HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("d7cbb0"))
	for obstacle in _packet.get("params",{}).get("momentum_obstacles",[]):
		var point: Vector2 = _rect.position + Vector2(obstacle.position) * factor
		var broken := int(obstacle.health) <= 0
		if obstacle.id == "final_plate" and not BattleMomentum._final_rush_active(_packet,_elapsed): continue
		if broken:
			for piece in range(3): draw_rect(Rect2(point + Vector2(piece * 3 - 4,3) * factor,Vector2(2,2) * factor),Color("776b60"))
		else:
			draw_rect(Rect2(point - Vector2(5,10) * factor,Vector2(10,20) * factor),Color("54494b"))
			draw_rect(Rect2(point - Vector2(5,10) * factor,Vector2(10,20) * factor),Color("dbc69b"),false,factor)
			draw_line(point - Vector2(3,7) * factor,point + Vector2(3,7) * factor,Color("dbc69b"),factor)
			draw_string(ThemeDB.fallback_font,point + Vector2(-3,4),"!" if obstacle.id == "final_plate" else str(obstacle.health),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
