extends Control
## Placeholder drawing only. Enemy rules are in BattleModel/definition data.
@onready var visual: Node2D = $Visual
@export_range(0.0,12.0,0.5) var hit_shake_strength: float = 4.0
@export_range(0.05,0.4,0.01) var hit_shake_duration: float = 0.16
var _nim_exhausted := false
var _hit_offset := Vector2.ZERO
var _hit_serial := -1
var _hit_queue := 0
var _hit_time := 0.0

@onready var _fx := preload("res://scripts/ui/pixel_fx.gd").new()

func _ready() -> void:
	add_child(_fx)
	set_process(false)
	resized.connect(_layout_visual)
	_layout_visual()

var _custom_visual: Node2D
var _custom_scene: PackedScene
var _death_tween: Tween
var _presentation_id: int = -1
var _death_started := false
var _cast_key := ""
var _warning_key := ""
var _warning_tween: Tween
var _presentation_offset := Vector2.ZERO

func set_presentation_offset(offset: Vector2) -> void:
	if _presentation_offset == offset: return
	_presentation_offset = offset
	_layout_visual()

func present_outcome(state: Dictionary) -> void:
	if visual.has_method("present_vital"):
		var value: Dictionary=state.get("enemy_state",{})
		visual.present_vital(String(value.get("vital_route","")),BattleVital.meter(value))
		if visual.has_method("present_vital_aspect"): visual.present_vital_aspect(String(state.get("attack",{}).get("pattern_id","")))
	_nim_exhausted=bool(state.get("enemy_state",{}).get("nim_battle",false)) and bool(state.get("enemy_state",{}).get("nim_exhausted",false))
	visual.scale.y=visual.scale.x*(0.82 if _nim_exhausted else 1.0)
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
		_presentation_id = id
		_reset_hit_shake()
		_hit_serial = int(state.get("enemy_hit_serial",0))
		_death_started = false
		if _death_tween != null: _death_tween.kill()
		modulate.a = 1.0
	var serial := int(state.get("enemy_hit_serial",0))
	if not state.get("active",false):
		_reset_hit_shake()
	elif _hit_serial >= 0 and serial > _hit_serial:
		_fx.play(&"counter-hit-burst" if serial - _hit_serial > 1 else &"hit-spark", size * 0.5)
		_hit_queue = mini(4,_hit_queue + serial - _hit_serial)
		set_process(true)
	_hit_serial = serial
	var warning_key := "%d:%d" % [id,int(state.get("turn",0))]
	if int(state.get("phase",0)) == BattleModel.Phase.ENEMY_ATTACK and state.get("final_attack_pending",false) and warning_key != _warning_key:
		_fx.play(&"super-flash-ring", size * 0.5, 1.0, Color(1, 1, 1, 0.78))
		_warning_key = warning_key
		if _warning_tween != null: _warning_tween.kill()
		_warning_tween = create_tween()
		for _index in range(3):
			_warning_tween.tween_property(visual,"modulate",Color(0.6,0.95,1),0.15)
			_warning_tween.tween_property(visual,"modulate",Color.WHITE,0.15)
	elif int(state.get("phase", 0)) == BattleModel.Phase.ENEMY_ATTACK and _cast_key != warning_key and not state.get("final_attack_pending", false):
		_cast_key = warning_key
		var boss := String(state.get("enemy_path", "")).get_file().get_basename()
		if boss in ["lance", "jherome", "yael"]:
			_fx.play(&"enrage-flare", Vector2(size.x * 0.5, size.y - 3), 1.0, Color(1, 0.8, 0.7, 0.65))
		else:
			_fx.play(&"attack-glint", size * 0.5 + Vector2(12, -8))
	if int(state.get("phase", 0)) == BattleModel.Phase.DEATH and not _death_started:
		_fx.play(&"death-poof", size * 0.5, 1.5)
		_death_started = true
		_death_tween = create_tween()
		_death_tween.tween_interval(0.5)
		_death_tween.tween_property(self, "modulate:a", 0.0, 1.0)
	elif state.get("outcome", "") == "killed" and int(state.get("phase", 0)) == BattleModel.Phase.END:
		modulate.a = 0.0

func present(definition: BattleEnemyDefinition, friendly: bool) -> void:
	var scene: PackedScene = definition.presentation_scene if definition != null else null
	if scene != _custom_scene:
		if is_instance_valid(_custom_visual):
			remove_child(_custom_visual)
			_custom_visual.queue_free()
		_custom_visual = null
		_custom_scene = scene
		if scene != null:
			_custom_visual = scene.instantiate() as Node2D
			add_child(_custom_visual)
			move_child(_fx, -1)
	visual = _custom_visual if is_instance_valid(_custom_visual) else $Visual
	$Visual.visible = visual == $Visual
	custom_minimum_size.y = 64.0 if _custom_visual != null else 48.0
	_layout_visual()
	visual.scale = Vector2.ONE * (definition.battle_visual_scale if definition != null else 1)
	visual.sprite_offset = definition.battle_sprite_offset if definition != null else Vector2.ZERO
	var frames: SpriteFrames = definition.battle_sprite_frames if definition != null else null
	var animation: StringName = definition.battle_animation if definition != null else &"idle"
	if definition != null and friendly and definition.battle_friendly_frames != null:
		var candidate := definition.battle_friendly_frames
		if candidate.has_animation(animation) and candidate.get_frame_count(animation) > 0:
			frames = candidate
	if _custom_visual != null and frames != null:
		for name in frames.get_animation_names():
			if frames.get_frame_count(name) > 0:
				var texture := frames.get_frame_texture(name,0)
				if texture != null: custom_minimum_size.y = maxf(custom_minimum_size.y,float(texture.get_height()) + 8.0)
		_layout_visual()
	# Nim's 70px idle extends into the existing top padding; preserve arena/button space.
	if definition != null and definition.enemy_id==&"nim": custom_minimum_size.y=64.0
	if visual.sprite_frames == frames and visual.animation == animation: return
	visual.animation = animation
	visual.sprite_frames = frames
	queue_redraw()

func _layout_visual() -> void:
	visual.position = Vector2(size.x * 0.5,size.y - 4.0) if is_instance_valid(_custom_visual) else size * 0.5
	visual.position += _presentation_offset + _hit_offset + Vector2(0,6 if _nim_exhausted else 0)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(_presentation_offset + _hit_offset)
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
