extends Node
## Cosmetic battle offset only. No camera, input, layout, or gameplay mutation.
@export_range(0.0,2.0,0.1) var strength_multiplier: float = 1.0
@export_range(0.0,8.0,0.5) var max_offset_pixels: float = 4.0
@export_range(0.0,8.0,0.5) var hit_strength: float = 3.0
@export_range(0.0,0.25,0.01) var hit_duration: float = 0.18
@export_range(0.0,24.0,0.5) var gravity_strength: float = 12.0
@export_range(0.0,0.25,0.01) var gravity_duration: float = 0.24
var _gravity_cues: Dictionary = {}
var _remaining := 0.0
var _duration := 0.0
var _strength := 0.0
var _clock := 0.0
@onready var controller: Node = get_parent().get_node("Controller")
@onready var cues: Node = get_parent().get_node("EmmanAttackAudio")
@onready var arena: Control = get_parent().get_node("Screen/SafeArea/Layout/BattleArena")
@onready var enemy: Control = get_parent().get_node("Screen/SafeArea/Layout/EnemyPresentation")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	cues.beat_impact.connect(kick)
	cues.presentation_reset.connect(reset)
	controller.state_changed.connect(_state_changed)
	controller.positions_changed.connect(_gravity_frame)
	get_tree().root.focus_exited.connect(reset)

func player_hit() -> void:
	kick(hit_strength,hit_duration)

func kick(strength: float, seconds: float, limit_pixels: float = -1.0) -> void:
	if get_tree().paused or not arena.is_visible_in_tree(): return
	var amplitude := clampf(strength * strength_multiplier,0,max_offset_pixels if limit_pixels < 0 else limit_pixels)
	if amplitude <= 0 or seconds <= 0: return
	# Concurrent beats refresh a single envelope instead of stacking transforms.
	_strength = maxf(_strength,amplitude)
	_remaining = maxf(_remaining,minf(seconds,0.25))
	_duration = _remaining
	if not is_processing(): _clock = 0.0
	_apply(Vector2(_strength,-_strength * 0.5).round())
	set_process(true)

func _process(delta: float) -> void:
	if get_tree().paused:
		reset()
		return
	_remaining = maxf(0,_remaining - delta)
	if _remaining <= 0:
		reset()
		return
	_clock += delta
	var envelope := pow(_remaining / _duration,2.0)
	var offset := Vector2(cos(_clock * 110),sin(_clock * 87 + 2.0)) * _strength * envelope
	_apply(offset.round()) # Whole internal pixels preserve crisp sprite edges.

func _apply(offset: Vector2) -> void:
	if is_instance_valid(arena): arena.set_presentation_offset(offset)
	if is_instance_valid(enemy): enemy.set_presentation_offset(offset)

func _state_changed(state: Dictionary) -> void:
	if not bool(state.get("active",false)) or int(state.get("phase",-1)) != BattleModel.Phase.DODGE:
		_gravity_cues.clear()
		reset()

func reset() -> void:
	_remaining = 0
	_duration = 0
	_strength = 0
	_clock = 0
	set_process(false)
	_apply(Vector2.ZERO)

func _exit_tree() -> void:
	reset()

func _gravity_frame(frame: Dictionary) -> void:
	if not controller.is_active() or int(controller.view.get("phase",-1)) != BattleModel.Phase.DODGE: return
	if int(frame.get("battle_id",-1)) != int(controller.view.get("battle_id",-2)) or int(frame.get("turn",-1)) != int(controller.view.get("turn",-2)): return
	for personal in frame.get("personal_arenas",[]):
		if int(personal.peer_id) != multiplayer.get_unique_id() or int(personal.mode) != 4: continue
		if personal.get("safe",true) or int(personal.get("health",0)) <= 0: continue
		var period := float(personal.get("gravity_period",BattlePersonalArenas.gravity_period(bool(personal.get("hard",false)))))
		var age := fposmod(float(personal.time),period)
		var activation := 1.35 if personal.get("mercy",false) else 0.45
		if age < activation or age > activation + 0.40: continue
		var key := "%d:%d:%d:%d" % [int(frame.battle_id),int(frame.turn),int(personal.round),int(personal.gravity_cycle)]
		if _gravity_cues.has(key): continue
		_gravity_cues[key] = true
		# Strong local presentation only; controls and authoritative collision stay fixed.
		kick(gravity_strength,gravity_duration,gravity_strength)
