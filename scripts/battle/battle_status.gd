extends Control
## Snapshot-only readouts. The animated gauge values never feed the model.
const UI = preload("res://scripts/ui/midnight_ui.gd")
signal clock_changed(value: String, tint: Color)
var _battle := -1
var _name := ""
var _special := ""
var _hp := 0
var _maximum := 1
var _hide_hp := false
var _turn := 0
var _time := ""
var _time_color := UI.GOLD
var _transition: Tween
var ratio := 0.0:
	set(value):
		ratio = value
		queue_redraw()

func _ready() -> void:
	resized.connect(queue_redraw)

func present(view: Dictionary) -> void:
	if not view.get("active", false):
		if _transition != null: _transition.kill()
		_battle = -1
		return
	var stats: Dictionary = view.get("enemy_state", {})
	var new_battle := _battle != int(view.battle_id)
	var current := int(view.enemy_health)
	_turn = int(view.turn)
	_name = String(view.enemy).to_upper()
	_maximum = maxi(1, int(view.get("enemy_max_health", current)))
	_hide_hp = false
	_special = ""
	var final := bool(view.get("final_attack_active", false))
	match String(view.get("enemy_path", "")).get_file().get_basename():
		"lance":
			_special = "%s %d" % ["BREAKING POINT" if final else "PRESSURE", roundi(stats.get("pressure", 0))]
			if int(stats.get("guard_actions", 0)) > 0: _special += "  |  GUARD"
		"yael":
			var awake := clampi(roundi(stats.get("awakening", 0)), 0, 100)
			_special = "AWAKENING %d  |  %s" % [awake, BattleYael.LABELS[BattleYael.tier(awake)]]
		"yhuan":
			var tension := clampi(roundi(stats.get("tension", 0)), 0, 100)
			_special = "TENSION %d  |  %s" % [tension, BattleYhuan.LABELS[BattleYhuan.tier(tension)]]
		"jherome", "jherome_pacifist":
			_hide_hp = int(view.phase) == BattleModel.Phase.START or final
			if final: _special = "THE FINAL SENTENCE"
			if stats.get("route_variant", "") == "pacifist":
				_hide_hp = true
				_special = String(stats.get("peace_stage", "OBSERVING")).replace("_", " ") + "  |  HOLDING BACK"
	if stats.get("nim_battle", false):
		_special = "FINAL ATTACK" if final else String(stats.get("peace_stage", "BLOCKED"))
		if int(view.phase) != BattleModel.Phase.DODGE:
			_special += "  |  C %d%%" % roundi(stats.get("convergence", 0))
	if stats.get("vital_battle", false):
		var route := String(stats.get("vital_route", ""))
		_hide_hp = route == "pacifist"
		_special = "%s %d%%" % [BattleVital.meter_name(route), roundi(BattleVital.meter(stats))]
	if new_battle or current != _hp:
		if _transition != null: _transition.kill()
		var goal := clampf(float(current) / _maximum, 0, 1)
		if new_battle or _hide_hp: ratio = goal
		else:
			_transition = create_tween()
			_transition.tween_property(self, "ratio", goal, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_hp = current
	_battle = int(view.battle_id)
	queue_redraw()

func show_time(remaining: float, final: bool) -> void:
	var next := "FINAL" if final else "%.1fs" % remaining if remaining >= 0 else ""
	if _time == next: return
	_time = next
	_time_color = UI.GOLD if remaining < 0 or remaining >= 5 or final else UI.ORANGE if remaining >= 3 else UI.RED
	clock_changed.emit(_time, _time_color)
	queue_redraw()

static func gauge(canvas: CanvasItem, at: Vector2, width: float, progress: float, tint: Color) -> void:
	if width < 1: return
	var bar := Rect2(at.round(), Vector2(width, 7))
	canvas.draw_rect(bar.grow(1), UI.INK)
	canvas.draw_rect(bar, UI.SHADOW)
	bar.size.x = roundf(width * progress)
	canvas.draw_rect(bar, tint)
	bar.size.y = 1
	canvas.draw_rect(bar, tint.lightened(0.2))

func _draw() -> void:
	if _battle == -1: return
	var available := floorf(minf(size.x * 0.43, get_viewport_rect().size.x * 0.5 - global_position.x - 52))
	var compact := UI.text_width(_name) + (0 if _hide_hp else 128) > available
	var name_width := UI.text_width(_name, compact)
	var hp_width := maxf(42, UI.text_width("%d HP" % _maximum))
	var width := minf(available, name_width + 22 + (0.0 if _hide_hp else hp_width + 76))
	var stacked := not _hide_hp and width < name_width + hp_width + 72
	var panel := Rect2(1, 1, width, 43 if stacked else 24)
	UI.draw_frame(self, panel, "status")
	var title := _name
	while UI.text_width(title, compact) > width - 20 and title.length() > 2:
		title = title.left(-2) + "…"
	UI.caption(self, title, Vector2(11, 13), UI.PAPER, compact)
	if not _hide_hp:
		var y := 32 if stacked else 13
		var right := width - hp_width - 10
		var left := 11.0 if stacked else 20.0 + name_width
		gauge(self, Vector2(left, y - 3), right - left - 7, ratio, UI.CORAL)
		UI.caption(self, "%d HP" % _hp, Vector2(right, y), UI.PAPER)
	if not _special.is_empty():
		var sub := Rect2(1, panel.end.y + 2, maxf(width, UI.text_width(_special, true) + 18), 18)
		UI.draw_frame(self, sub, "status")
		UI.caption(self, _special, sub.position + Vector2(9, 9), UI.GOLD, true)
	var turn := "TURN %d" % _turn
	var span := maxf(65, UI.text_width(turn))
	var clock := 0 if _time.is_empty() else 68
	var start := size.x - span - 42 - clock
	UI.draw_frame(self, Rect2(start, 1, size.x - start - 1, 24), "status")
	draw_texture(UI.icon(5), Vector2(start + 8, 4), UI.GOLD)
	UI.caption(self, turn, Vector2(start + 32, 13), UI.PAPER)
	if clock > 0:
		draw_rect(Rect2(size.x - clock, 6, 1, 14), UI.RULE)
		UI.caption(self, _time, Vector2(size.x - 10 - UI.text_width(_time), 13), _time_color)
