extends Control
const SOUL: PackedScene = preload("res://scenes/battle/soul.tscn")
const COLORS: Array[Color] = [Color(0.95, 0.7, 0.3), Color(0.3, 0.8, 0.9), Color(0.7, 0.5, 0.9), Color(0.5, 0.85, 0.5)]
var _positions: Dictionary = {}
@onready var souls: Node2D = $Players/Souls
func _ready() -> void:
	resized.connect(_layout_souls)
func _arena_rect() -> Rect2:
	var scale_factor := minf((size.x - 8) / BattleModel.ARENA_SIZE.x, (size.y - 8) / BattleModel.ARENA_SIZE.y)
	var extent := BattleModel.ARENA_SIZE * scale_factor
	return Rect2((size - extent) * 0.5, extent)
func present(members: Array) -> void:
	var wanted: Array[String] = []
	for member in members:
		var id := str(member.peer_id)
		wanted.append(id)
		var soul := souls.get_node_or_null(id)
		if soul == null:
			soul = SOUL.instantiate()
			soul.name = id
			souls.add_child(soul)
			soul.position = _arena_rect().position + member.position * (_arena_rect().size / BattleModel.ARENA_SIZE)
		soul.tint = COLORS[int(member.slot) % 4]
		soul.alive = int(member.health) > 0
		soul.queue_redraw()
		_positions[id] = member.position
	for soul in souls.get_children():
		if soul.name not in wanted:
			souls.remove_child(soul)
			soul.queue_free()
	_layout_souls()
func apply_positions(positions: Dictionary) -> void:
	_positions = positions.duplicate()
	_layout_souls()
func _layout_souls() -> void:
	queue_redraw()
	if not is_node_ready(): return
	var rect := _arena_rect()
	for soul in souls.get_children():
		if _positions.has(String(soul.name)):
			soul.scale = rect.size / BattleModel.ARENA_SIZE
			soul.destination = rect.position + _positions[String(soul.name)] * (rect.size / BattleModel.ARENA_SIZE)
func _draw() -> void:
	var rect := _arena_rect()
	draw_rect(rect, Color(0.055, 0.075, 0.1))
	draw_rect(rect, Color(0.7, 0.8, 0.85), false, 2)
