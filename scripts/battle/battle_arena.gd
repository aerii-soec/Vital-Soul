extends Control
const SOUL: PackedScene = preload("res://scenes/battle/soul.tscn")
const COLORS: Array[Color] = [Color(0.95, 0.7, 0.3), Color(0.3, 0.8, 0.9), Color(0.7, 0.5, 0.9), Color(0.5, 0.85, 0.5)]
var _attack: Dictionary = {}
var _attack_elapsed: float = 0.0
var _attack_sync_time_msec: int = 0
var _positions: Dictionary = {}
var _timeline := BattleAttackPatterns.Timeline.new()
var _active_hazard_count: int = 0
var touch_reserved_width: float = 0.0
@onready var souls: Node2D = $Players/Souls
func _ready() -> void:
	resized.connect(_on_resize)
	set_process(false)

func get_active_hazard_count() -> int:
	return _active_hazard_count if is_visible_in_tree() and not _attack.is_empty() else 0

func _on_resize() -> void:
	_layout_souls()
	queue_redraw()

func set_battle_visible(enabled: bool) -> void:
	set_process(enabled and not _attack.is_empty())
	for soul in souls.get_children(): soul.set_process(enabled and not soul.position.is_equal_approx(soul.destination))
func _arena_rect() -> Rect2:
	var available := Vector2(maxf(1, size.x - touch_reserved_width), size.y)
	var scale_factor := maxf(0.01, minf((available.x - 8) / BattleModel.ARENA_SIZE.x, (available.y - 8) / BattleModel.ARENA_SIZE.y))
	var extent := BattleModel.ARENA_SIZE * scale_factor
	return Rect2(Vector2(touch_reserved_width, 0) + (available - extent) * 0.5, extent)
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
			soul.identifier = str(
				int(member.slot) + 1
			)
			soul.position = _arena_rect().position + member.position * (_arena_rect().size / BattleModel.ARENA_SIZE)
		soul.tint = COLORS[int(member.slot) % 4]
		soul.alive = int(member.health) > 0
		soul.queue_redraw()
		_positions[id] = member.position
	for soul in souls.get_children():
		if soul.name not in wanted:
			_positions.erase(String(soul.name))
			souls.remove_child(soul)
			soul.queue_free()
	_layout_souls()
func apply_positions(positions: Dictionary) -> void:
	_positions = positions.duplicate()
	_layout_souls()
func _layout_souls() -> void:
	if not is_node_ready(): return
	var rect := _arena_rect()
	for soul in souls.get_children():
		if _positions.has(String(soul.name)):
			soul.scale = rect.size / BattleModel.ARENA_SIZE
			soul.destination = rect.position + _positions[String(soul.name)] * (rect.size / BattleModel.ARENA_SIZE)
func _draw() -> void:
	var rect := _arena_rect()

	draw_rect(
		rect,
		Color(0.055, 0.075, 0.1)
	)

	draw_rect(
		rect,
		Color(0.7, 0.8, 0.85),
		false,
		2
	)

	_draw_attack(rect)
func set_attack(packet: Dictionary) -> void:
	if packet.is_empty():
		clear_attack()
		return

	var current_id := String(_attack.get("attack_id", ""))
	var incoming_id := String(packet.get("attack_id", ""))

	if current_id == incoming_id:
		return

	_attack = packet.duplicate(true)
	_timeline.configure(String(_attack.pattern_id), int(_attack.seed), _attack.params)
	set_process(is_visible_in_tree())
	_attack_elapsed = 0.0
	_attack_sync_time_msec = Time.get_ticks_msec()

	queue_redraw()


func sync_attack_elapsed(elapsed: float) -> void:
	_attack_elapsed = maxf(0.0, elapsed)
	_attack_sync_time_msec = Time.get_ticks_msec()

	queue_redraw()


func clear_attack() -> void:
	if _attack.is_empty(): return
	_attack.clear()
	_active_hazard_count = 0
	set_process(false)
	_attack_elapsed = 0.0
	_attack_sync_time_msec = 0

	queue_redraw()


func _visual_attack_elapsed() -> float:
	if _attack.is_empty():
		return 0.0

	if _attack_sync_time_msec <= 0:
		return _attack_elapsed

	var since_sync := (
		Time.get_ticks_msec() - _attack_sync_time_msec
	) / 1000.0

	return _attack_elapsed + since_sync
func _process(_delta: float) -> void:
	if not _attack.is_empty():
		queue_redraw()
func _arena_scale() -> float:
	var rect := _arena_rect()

	return rect.size.x / BattleModel.ARENA_SIZE.x


func _to_screen(logical_position: Vector2) -> Vector2:
	var rect := _arena_rect()

	return rect.position + (
		logical_position *
		(rect.size / BattleModel.ARENA_SIZE)
	)
func _draw_attack(rect: Rect2) -> void:
	if _attack.is_empty():
		return

	var elapsed := _visual_attack_elapsed()

	var hazards := _timeline.evaluate(elapsed)
	_active_hazard_count = hazards.size()

	var scale_factor := rect.size.x / BattleModel.ARENA_SIZE.x
	var axis_scale := rect.size / BattleModel.ARENA_SIZE

	for hazard in hazards:
		var damaging := bool(
			hazard.get("damaging", true)
		)

		var color := (
			Color(1.0, 0.25, 0.2, 0.85)
			if damaging
			else Color(1.0, 0.75, 0.2, 0.35)
		)

		match String(hazard.shape):
			"circle":
				draw_circle(
					rect.position + hazard.center * axis_scale,
					float(hazard.radius) * scale_factor,
					color
				)

			"ring":
				draw_arc(
					rect.position + hazard.center * axis_scale,
					float(hazard.radius) * scale_factor,
					0.0,
					TAU,
					48,
					color,
					maxf(
						1.0,
						float(hazard.thickness) *
						scale_factor
					)
				)
