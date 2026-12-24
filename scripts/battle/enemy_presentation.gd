extends Control
## Portrait and one-shot cues from authoritative battle snapshots.
@onready var visual: Node2D = $Visual
@export_range(0.0,12.0,0.5) var hit_shake_strength: float = 4.0
@export_range(0.05,0.4,0.01) var hit_shake_duration: float = 0.16
var _nim_exhausted := false
var _hit_offset := Vector2.ZERO
var _hit_serial := -1
var _hit_queue := 0
var _hit_time := 0.0
var _frame_height := 0.0
var _requested_scale := 1.0

@onready var _fx := preload("res://scripts/ui/pixel_fx.gd").new()
@onready var _charge := preload("res://scripts/battle/enemy_charge.gd").new()
@onready var _fight := preload("res://scripts/battle/fight_effects.gd").new()
@onready var _impact := preload("res://scripts/battle/impact_frames.gd").new()

func _ready() -> void:
	add_child(_charge)
	move_child(_charge, 0)
	add_child(_fx)
	add_child(_fight)
	add_child(_impact)
	_fight.contact.connect(_contact)
	set_process(false)
	resized.connect(_layout_visual)
	_layout_visual()

func _contact() -> void:
	var art: CanvasItem = visual if is_instance_valid(_custom_visual) else self
	if visual.has_art(): art = visual.sprite
	_impact.play(art, true)

var _custom_visual: Node2D
var _custom_scene: PackedScene
var _death_tween: Tween
var _presentation_id: int = -1
var _death_started := false
var _warning_turn := -1
var _presentation_offset := Vector2.ZERO

func set_presentation_offset(offset: Vector2) -> void:
	if _presentation_offset == offset: return
	_presentation_offset = offset
	_layout_visual()

func present_outcome(state: Dictionary, definition: BattleEnemyDefinition, souls: Node2D) -> BattleFXTheme:
	if not state.get("active", false) or definition == null:
		_presentation_id = -1
		_impact.reset()
		_reset_hit_shake()
		_charge.reset()
		_fight.reset()
		return null
	if visual.has_method("present_vital"):
		var value: Dictionary=state.get("enemy_state",{})
		visual.present_vital(String(value.get("vital_route","")),BattleVital.meter(value))
		if visual.has_method("present_vital_aspect"): visual.present_vital_aspect(String(state.get("attack",{}).get("pattern_id","")))
	_nim_exhausted=bool(state.get("enemy_state",{}).get("nim_battle",false)) and bool(state.get("enemy_state",{}).get("nim_exhausted",false))
	_layout_visual()
	if visual.has_method("present_intro"):
		visual.present_intro(int(state.get("phase",0)) == BattleModel.Phase.ENEMY_ATTACK and bool(state.get("final_attack_pending",false)))
	if visual.has_method("present_attack"):
		visual.present_attack(String(state.get("attack",{}).get("pattern_id","")),bool(state.get("final_attack_active",false)))
	if visual.has_method("present_fracture"):
		visual.present_fracture(float(state.get("enemy_state",{}).get("pressure",0)),int(state.get("enemy_state",{}).get("guard_actions",0)) > 0)
	if visual.has_method("present_awakening"):
		visual.present_awakening(float(state.get("enemy_state",{}).get("awakening",0)),bool(state.get("final_attack_active",false)))
	if visual.has_method("present_hand"):
		var holding := false
		if int(state.get("phase",0)) == BattleModel.Phase.RESOLVE_PLAYER_ACTIONS:
			for member in state.get("members",[]):
				if member.get("act_id","") == "hold_hand": holding = true
		visual.present_hand(holding)
	if visual.has_method("present_tension"):
		visual.present_tension(float(state.get("enemy_state",{}).get("tension",0)),String(state.get("enemy_state",{}).get("puppet_state","AFRAID")),bool(state.get("final_attack_completed",false)) and bool(state.get("enemy_state",{}).get("stayed",false)))
	var id := int(state.get("battle_id", -1))
	if id != _presentation_id:
		_impact.reset()
		_presentation_id = id
		_warning_turn = -1
		_charge.reset()
		_fight.reset()
		_fight.prepare(state.members)
		_reset_hit_shake()
		_hit_serial = int(state.get("enemy_hit_serial",0))
		_death_started = false
		if _death_tween != null: _death_tween.kill()
		modulate.a = 1.0
	_charge.present(state, definition)
	if int(state.phase) == BattleModel.Phase.DODGE and _fight.is_processing():
		_fight.finish()
	var serial := int(state.get("enemy_hit_serial",0))
	if _hit_serial >= 0 and serial > _hit_serial:
		_fight.strike(state.members, souls, serial - _hit_serial)
		_hit_queue = mini(4,_hit_queue + serial - _hit_serial)
		set_process(true)
	_hit_serial = serial
	if int(state.phase) == BattleModel.Phase.ENEMY_ATTACK and state.get("final_attack_pending",false) and _warning_turn != int(state.turn):
		_warning_turn = int(state.turn)
		_fx.play(&"super-flash-ring", size * 0.5, 0.75, Color(_charge.theme.ink, 0.78))
	if int(state.get("phase", 0)) == BattleModel.Phase.DEATH and not _death_started:
		_fx.play(&"death-poof", size * 0.5, 1.5)
		_death_started = true
		_death_tween = create_tween()
		_death_tween.tween_interval(0.5)
		_death_tween.tween_property(self, "modulate:a", 0.0, 1.0)
	elif state.get("outcome", "") == "killed" and int(state.get("phase", 0)) == BattleModel.Phase.END:
		modulate.a = 0.0
	return _charge.theme

func present(definition: BattleEnemyDefinition, friendly: bool) -> void:
	var scene: PackedScene = definition.presentation_scene if definition != null else null
	var scene_changed := scene != _custom_scene
	if scene_changed:
		_impact.reset()
		if is_instance_valid(_custom_visual):
			remove_child(_custom_visual)
			_custom_visual.queue_free()
		_custom_visual = null
		_custom_scene = scene
		if scene != null:
			_custom_visual = scene.instantiate() as Node2D
			add_child(_custom_visual)
			move_child(_fx, -1)
			move_child(_fight, -1)
	visual = _custom_visual if is_instance_valid(_custom_visual) else $Visual
	$Visual.visible = visual == $Visual
	_requested_scale = float(definition.battle_visual_scale) if definition != null else 1.0
	visual.sprite_offset = definition.battle_sprite_offset if definition != null else Vector2.ZERO
	var frames: SpriteFrames = definition.battle_sprite_frames if definition != null else null
	var animation: StringName = definition.battle_animation if definition != null else &"idle"
	if definition != null and friendly and definition.battle_friendly_frames != null:
		var candidate := definition.battle_friendly_frames
		if candidate.has_animation(animation) and candidate.get_frame_count(animation) > 0:
			frames = candidate
	if not scene_changed and visual.sprite_frames == frames and visual.animation == animation:
		_layout_visual()
		return
	_frame_height = 0.0
	if frames != null and frames.has_animation(animation):
		for i in range(frames.get_frame_count(animation)):
			var texture := frames.get_frame_texture(animation, i)
			if texture != null: _frame_height = maxf(_frame_height, texture.get_height())
	_layout_visual()
	visual.animation = animation
	visual.sprite_frames = frames
	queue_redraw()

func _layout_visual() -> void:
	# Fit unusually tall source cells (including Wilson's) without editing any frames.
	# Feet-aligned art can use the top padding. Centered sprites must clear the arena.
	var available := size.y + (8 if _custom_visual != null else 4)
	var scale_ratio := minf(_requested_scale, available / maxf(_frame_height, 1))
	visual.scale = Vector2(scale_ratio, scale_ratio * (0.82 if _nim_exhausted else 1.0))
	var feet := size.y - 4.0
	var half_height := minf(feet / 2, _frame_height * scale_ratio * 0.5)
	var center := Vector2(size.x * 0.5, feet - half_height)
	var offset: Vector2 = visual.sprite_offset * visual.scale
	visual.position = Vector2(center.x, feet) if is_instance_valid(_custom_visual) else center - Vector2(0, offset.y)
	if _frame_height == 0: visual.position = size * 0.5
	_charge.position = ((center if _frame_height > 0 else size * 0.5) + _presentation_offset).round()
	_fight.position = _charge.position + _hit_offset + Vector2(offset.x, 0)
	_impact.position = _fight.position
	visual.position += _presentation_offset + _hit_offset + Vector2(0,6 if _nim_exhausted else 0)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(_presentation_offset + _hit_offset)
	if is_node_ready() and visual.visible and not is_instance_valid(_custom_visual) and visual.has_art():
		var base := Vector2(size.x * 0.5, size.y - 4).round()
		var width := roundf(clampf(_frame_height * visual.scale.y * 0.36, 8, 24))
		draw_rect(Rect2(base - Vector2(width, 1), Vector2(width * 2, 2)), Color(MidnightUI.INK, 0.65))
		draw_rect(Rect2(base - Vector2(width - 4, 2), Vector2(width * 2 - 8, 4)), Color(MidnightUI.INK, 0.42))
	if is_node_ready() and (visual.has_art() or (visual.has_method("has_presentation") and visual.has_presentation())): return
	var center := size * 0.5
	draw_rect(Rect2(center + Vector2(-15, -15), Vector2(30, 30)), Color(0.65, 0.7, 0.75))
	draw_rect(Rect2(center + Vector2(-5, -5), Vector2(10, 10)), Color(0.2, 0.3, 0.4), false, 2)

func _process(delta: float) -> void:
	if _hit_queue <= 0:
		_reset_hit_shake()
		return
	_hit_time += delta
	var duration := maxf(0.05,hit_shake_duration)
	if _hit_time >= duration:
		_hit_time = 0.0
		_hit_queue -= 1
		if _hit_queue <= 0:
			_reset_hit_shake()
			return
	var envelope := 1.0 - _hit_time / duration
	_hit_offset = (Vector2(cos(_hit_time * 120),sin(_hit_time * 95) * 0.35) * hit_shake_strength * envelope).round()
	_layout_visual()
func _reset_hit_shake() -> void:
	_hit_offset = Vector2.ZERO
	_hit_queue = 0
	_hit_time = 0.0
	set_process(false)
	if is_instance_valid(visual): _layout_visual()
