extends Node2D
## At most seven lightweight copies, shared SpriteFrames, no physics or network peers.
const VISUAL := preload("res://scenes/art/james_visual.tscn")
var _copies: Array[Node2D] = []
var _anchors: Array = []
var _rect := Rect2()
var _active := false
func _ready() -> void:
	set_process(false)

func ensure_copies() -> void:
	if not _copies.is_empty(): return
	for index in range(7):
		var copy := VISUAL.instantiate() as Node2D
		copy.name = "Projection%d" % index
		copy.visible = false
		add_child(copy)
		_copies.append(copy)
func present(data: Dictionary, rect: Rect2, focused: bool) -> void:
	if data.is_empty() and not _active: return
	_active = not data.is_empty()
	_rect = rect
	var poses: Array = data.get("poses",[])
	for index in range(_copies.size()):
		var copy := _copies[index]
		copy.visible = index < poses.size() and bool(poses[index].visible)
		if not copy.visible: continue
		copy.position = rect.position + Vector2(poses[index].position) * rect.size / BattleModel.ARENA_SIZE
		copy.scale = Vector2.ONE * minf(0.45,rect.size.y / 160.0)
		copy.present_truth(bool(poses[index].real),focused)
	_anchors = []
	for anchor in data.get("anchors",[]):
		if anchor.id not in data.get("broken",[]): _anchors.append(anchor)
	queue_redraw()
func _draw() -> void:
	for anchor in _anchors:
		var point: Vector2 = _rect.position + Vector2(anchor.position) * _rect.size / BattleModel.ARENA_SIZE
		draw_rect(Rect2(point - Vector2(5,5),Vector2(10,10)),Color("dcc8a2"),false,2)
		draw_string(ThemeDB.fallback_font,point + Vector2(-6,4),"A",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)
