extends CanvasLayer
## Scene composition, layout and visual state only; battle rules live in Controller.
@onready var controller: Node = $Controller
@onready var arena: Control = $Screen/SafeArea/Layout/BattleArena
@onready var portrait: Control = $Screen/SafeArea/Layout/EnemyPresentation
@onready var ui: Control = $Screen/SafeArea/Layout/BattleUI
@onready var joystick: Control = $Screen/SafeArea/Layout/BattleArena/Joystick
var _local_health: int = -1
var _health_battle: int = -1
var _audio_battle: int = -1
var _audio_phase: int = -1
var _local_mode := 0
var _local_phased := false
var _void_audio_cue := ""
var _creator_mode := 0
var _creator_parries := 0
var _creator_control_label: Label
var _joystick_swapped := false
var _joystick_target := Vector2.INF
var _joystick_tween: Tween
var _last_hp_cap := 0
var _nim_audio_id := -1
var _nim_break_serial := 0
var _nim_stage := ""
func _ready() -> void:
	add_to_group("battle_mobile_view")
	_creator_control_label = Label.new()
	_creator_control_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_creator_control_label.add_theme_font_size_override("font_size",11)
	_creator_control_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_creator_control_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_creator_control_label.z_index = 10
	arena.add_child(_creator_control_label)
	SaveManager.setting_changed.connect(_setting_changed)
	controller.state_changed.connect(_present)
	controller.positions_changed.connect(_positions)
	get_tree().root.focus_exited.connect(reset_dodge_touch)
	_present(controller.view)
	joystick.visibility_changed.connect(_layout_touch)
	arena.resized.connect(_layout_touch)
	ui.minimum_size_changed.connect(_fit_portrait)
	$Screen/SafeArea.safe_area_changed.connect(_fit_portrait)
	$Screen.resized.connect(_fit_portrait)
	_fit_portrait()
	_layout_touch()

func _fit_portrait() -> void:
	# Preserve the arena minimum and the full touch targets when the battle log wraps.
	var safe: MarginContainer = $Screen/SafeArea
	var margins := safe.get_theme_constant("margin_top") + safe.get_theme_constant("margin_bottom")
	var spacing: int = 2 * $Screen/SafeArea/Layout.get_theme_constant("separation")
	portrait.fit_space($Screen.size.y - margins - spacing - ui.get_combined_minimum_size().y - arena.get_combined_minimum_size().y)

func _setting_changed(key: String, _value: Variant) -> void:
	if key.begins_with("mobile_control_"): _layout_touch()

func _layout_touch(animate: bool = false) -> void:
	if not is_node_ready(): return
	joystick.modulate.a = float(SaveManager.get_setting("mobile_control_opacity", 0.75))
	var extent := minf(96.0 * float(SaveManager.get_setting("mobile_control_size", 1.0)), maxf(56, arena.size.y - 8))
	joystick.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	joystick.size = Vector2.ONE * extent
	var original_right: bool = SaveManager.get_setting("mobile_control_side","left") == "right"
	var right: bool = not original_right if _joystick_swapped else original_right
	var target := Vector2(maxf(4,arena.size.x - extent - 4) if right else 4,maxf(4,arena.size.y - extent - 4))
	var corrupt := bool(controller.view.get("attack",{}).get("params",{}).get("genocide",false))
	# Reserve both sides throughout corruption-enabled attacks so swapping never shifts Souls.
	arena.touch_reserved_width = (extent + 16) * (2 if corrupt else 1) if joystick.visible else 0.0
	arena.touch_reserved_left = (extent + 16 if corrupt or not original_right else 0.0) if joystick.visible else 0.0
	if target != _joystick_target:
		_joystick_target = target
		if _joystick_tween != null: _joystick_tween.kill()
		joystick.reset()
		if animate and joystick.visible:
			_joystick_tween = create_tween().set_parallel(true)
			_joystick_tween.tween_property(joystick,"position",target,0.25).set_trans(Tween.TRANS_QUAD)
			joystick.modulate.a *= 0.4
			_joystick_tween.tween_property(joystick,"modulate:a",float(SaveManager.get_setting("mobile_control_opacity",0.75)),0.25)
		else: joystick.position = target
	_creator_control_label.size.x = arena.size.x
	arena._on_resize()
func _present(state: Dictionary) -> void:
	if int(state.get("phase",0)) != BattleModel.Phase.DODGE:
		_void_audio_cue = ""
		_clear_creator_controls()
	# Yael's freeze/compression are visual cues; keep the battle music continuous.
	# Also clear any old presentation mute on state refresh/resume/late join.
	AudioManager.set_battle_silence(false)
	AudioManager.present_battle(bool(state.get("active", false)), controller.enemy.battle_music if controller.enemy != null else null)
	if state.get("active", false):
		var id := int(state.battle_id)
		var phase := int(state.phase)
		var first_snapshot := _audio_battle != id
		if first_snapshot and phase == BattleModel.Phase.START: AudioManager.play_event(&"battle_start")
		elif not first_snapshot and phase != _audio_phase:
			if phase == BattleModel.Phase.ENEMY_ATTACK:
				AudioManager.play_event(&"battle_enemy_attack")
				if state.get("final_attack_pending",false): AudioManager.play_event(&"pulse_warning")
			elif phase == BattleModel.Phase.END: AudioManager.play_event(&"battle_end")
		_audio_battle = id
		_audio_phase = phase
	var active := bool(state.get("active", false))
	if $Screen.visible != active:
		get_tree().call_group("room_pixel_effects", "set_visible", not active)
	$Screen.visible = active
	arena.set_battle_visible($Screen.visible)
	ui.present(state)
	portrait.present(controller.enemy, bool(state.get("enemy_friendly", false)))
	arena.fx_theme = portrait.present_outcome(state, controller.enemy, arena.souls)
	if controller.enemy != null and controller.enemy.enemy_id in [&"james",&"renz",&"lance"]:
		portrait.visual.visible = int(state.get("phase",0)) != BattleModel.Phase.DODGE
	if controller.enemy != null and controller.enemy.enemy_id==&"nim": AudioManager.set_battle_duck(bool(state.get("active",false)) and bool(state.get("enemy_state",{}).get("nim_exhausted",false)))
	if not $Screen.visible:
		arena.clear_attack()
		reset_dodge_touch()
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and $Screen.is_ancestor_of(focused): focused.release_focus()
		return
	arena.present(state.members, int(state.get("final_hp_cap", 0)))
	arena.apply_audience(state.get("audience",{}))
	arena.apply_momentum(state.get("momentum",{}),state.get("members",[]).filter(func(m: Dictionary) -> bool: return m.get("bracing",false)).map(func(m: Dictionary) -> int: return m.peer_id))
	if int(state.phase) == BattleModel.Phase.DODGE:
		arena.set_attack(
			state.get("attack", {})
		)
	else:
		arena.clear_attack()
	var participating := false
	for member in state.members:
		if int(member.peer_id) == multiplayer.get_unique_id():
			participating = int(member.health) > 0
			var mode := int(member.get("resonance_mode",0))
			var phased := bool(member.get("phased",false))
			if mode != _local_mode and mode != 0: AudioManager.play_event(&"pulse_warning")
			elif mode == 2 and phased != _local_phased: AudioManager.play_event(&"ui_confirm")
			_local_mode = mode
			_local_phased = phased
			if _health_battle == int(state.battle_id) and _local_health > int(member.health) and not (_last_hp_cap != 8 and int(state.get("final_hp_cap",0)) == 8):
				AudioManager.play_event(&"battle_damage")
				get_tree().call_group("local_input_gate", "damage_haptic")
				$BattleScreenShake.player_hit()
			_health_battle = int(state.battle_id)
			_local_health = int(member.health)
	_last_hp_cap = int(state.get("final_hp_cap",0))
	var debug := "--touch-controls" in OS.get_cmdline_user_args()
	for overlay in get_tree().get_nodes_in_group("local_touch_controls"):
		if overlay.debug_show_controls: debug = true
	joystick.debug_mouse_enabled = debug
	joystick.visible = int(state.phase) == BattleModel.Phase.DODGE and participating and (debug or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available())
	_layout_touch()
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): joystick.reset()
	_positions(controller.soul_frame)
func _positions(frame: Dictionary) -> void:
	if not controller.is_active():
		return

	if not frame.has("battle_id"):
		return

	if int(controller.view.phase) != BattleModel.Phase.DODGE:
		return

	if (
		int(frame.battle_id) ==
		int(controller.view.battle_id)
		and
		int(frame.turn) ==
		int(controller.view.turn)
	):
		_apply_creator_controls(frame.get("creator_controls",{}).get(str(multiplayer.get_unique_id()),{}),frame.get("personal_arenas",[]))
		if BattleNim.enabled(controller.view.get("attack",{})): ui.present_nim_frame(controller.view.attack,float(frame.get("attack_elapsed",0)))
		if controller.view.get("enemy_state",{}).get("route_variant","") == "pacifist":
			var component := BattleJherome.component(controller.view.get("attack",{}),float(frame.get("attack_elapsed",0)))
			_creator_control_label.text = BattleJherome.MERCY.cue(String(component.pattern),float(component.time),component.params)
		if BattleNim.enabled(controller.view.get("attack",{})):
			if _nim_audio_id!=int(frame.battle_id):
				_nim_audio_id=int(frame.battle_id)
				_nim_break_serial=int(frame.get("nim",{}).get("break_serial",0))
				_nim_stage=""
			var serial:=int(frame.get("nim",{}).get("break_serial",0))
			if serial>_nim_break_serial: AudioManager.play_event(&"pulse_warning")
			_nim_break_serial=serial
			var step:=String(BattleNim.stage(controller.view.attack,float(frame.get("attack_elapsed",0))).get("name",""))
			if step!=_nim_stage and not step.is_empty(): AudioManager.play_event(&"pulse_warning")
			_nim_stage=step
		arena.apply_nim_frame(frame.get("nim",{}),frame.get("personal_arenas",[]),frame.get("invulnerable_peers",[]))
		arena.apply_vital_frame(frame.get("vital",{}))
		arena.apply_hit_protection(frame.get("invulnerable_peers",[]))
		arena.apply_creator_frame(frame.get("personal_arenas",[]),frame.get("creator_echoes",{}))
		for personal in frame.get("personal_arenas",[]):
			if int(personal.peer_id) != multiplayer.get_unique_id(): continue
			var mode := int(personal.mode)
			if mode != _creator_mode:
				_creator_mode = mode
				_creator_parries = 0
				if mode != 0: AudioManager.play_event(&"pulse_warning")
			var parries: int = personal.get("parried",[]).size()
			if parries > _creator_parries: AudioManager.play_event(&"ui_confirm")
			_creator_parries = parries
		arena.apply_positions(
			frame.positions
		)

		arena.apply_audience(frame.get("audience",{}),frame.get("charmed_peers",[]))
		arena.apply_momentum(frame.get("momentum",{}),frame.get("braced_peers",[]))
		arena.apply_puppet_status(frame.get("grabbed_peers",[]))
		arena.apply_fracture_status(frame.get("fractured_peers",[]),frame.get("slowed_peers",[]))
		arena.apply_link_frame(frame.get("links",[]))
		arena.sync_attack_elapsed(
			float(
				frame.get(
					"attack_elapsed",
					0.0
				)
			)
		)
		if BattleJherome.enabled(controller.view.get("attack",{})):
			# Keep the golden-period pause visual; battle music must continue.
			AudioManager.set_battle_silence(false)
		if BattleYhuan.enabled(controller.view.get("attack",{})):
			# Keep Yhuan's music continuous through opening beats and The Last String.
			AudioManager.set_battle_silence(false)
		var cue := BattleYael.audio_cue(controller.view.get("attack",{}),float(frame.get("attack_elapsed",0)))
		if cue != _void_audio_cue:
			_void_audio_cue = cue
			AudioManager.set_battle_silence(false)
			if cue == "COMPRESS": AudioManager.play_event(&"pulse_warning")

func _exit_tree() -> void:
	_clear_creator_controls()
	AudioManager.set_battle_silence(false)
func get_dodge_touch_vector() -> Vector2:
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): return Vector2.ZERO
	return joystick.movement_vector if joystick.is_visible_in_tree() else Vector2.ZERO
func reset_dodge_touch() -> void:
	if is_node_ready(): joystick.reset()

func _apply_creator_controls(control: Dictionary, personal: Array) -> void:
	for member in controller.view.get("members",[]):
		if int(member.peer_id) == multiplayer.get_unique_id() and int(member.health) <= 0: control = {}
	if NetworkManager.is_disconnecting: control = {}
	if not is_instance_valid(_creator_control_label): return
	_creator_control_label.text = String(control.get("label",""))
	for state in personal:
		if int(state.peer_id) == multiplayer.get_unique_id() and int(state.mode) == 4 and control.get("inverted",false):
			_creator_control_label.text = "INVERTED JUMP: PRESS WITH GRAVITY"
	var swapped := bool(control.get("swap",false))
	if swapped != _joystick_swapped:
		_joystick_swapped = swapped
		_layout_touch(true)
func _clear_creator_controls() -> void:
	if is_instance_valid(_creator_control_label): _creator_control_label.text = ""
	if _joystick_tween != null: _joystick_tween.kill()
	_joystick_swapped = false
	_joystick_target = Vector2.INF
	if is_node_ready() and is_instance_valid(joystick):
		joystick.reset()
		_layout_touch()
