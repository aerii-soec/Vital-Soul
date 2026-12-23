extends CanvasLayer
## Scene composition, layout and visual state only; battle rules live in Controller.
@onready var controller: Node = $Controller
@onready var arena: Control = $Screen/SafeArea/Layout/BattleArena
@onready var portrait: Control = $Screen/SafeArea/Layout/EnemyPresentation
@onready var ui: Control = $Screen/SafeArea/Layout/BattleUI
@onready var layout: Control = $Screen/SafeArea/Layout
@onready var joystick: Control = $Screen/SafeArea/Layout/TouchRoot/Joystick
@onready var backdrop: Control = $Screen/Backdrop
var _local_health: int = -1
var _health_battle: int = -1
var _audio_battle: int = -1
var _audio_phase: int = -1
var _local_mode := 0
var _local_phased := false
var _void_audio_cue := ""
var _creator_mode := 0
var _creator_parries := 0
@onready var _hint: Label = $Screen/SafeArea/Layout/BattleUI/Controls/Hint
var _joystick_swapped := false
var _joystick_target := Vector2.INF
var _joystick_tween: Tween
var _last_hp_cap := 0
var _nim_audio_id := -1
var _nim_break_serial := 0
var _nim_stage := ""
func _ready() -> void:
	add_to_group("battle_mobile_view")
	_hint.add_theme_color_override("font_color", MidnightUI.GOLD)
	SaveManager.setting_changed.connect(_setting_changed)
	controller.state_changed.connect(_present)
	controller.positions_changed.connect(_positions)
	get_tree().root.focus_exited.connect(reset_dodge_touch)
	_present(controller.view)
	layout.layout_changed.connect(_on_layout_changed)
	joystick.visibility_changed.connect(_layout_touch)
	layout.arrange()

func _setting_changed(key: String, _value: Variant) -> void:
	if key.begins_with("mobile_control_"): _layout_touch()

func _on_layout_changed() -> void:
	if not is_node_ready(): return
	backdrop.align_stage(arena.global_position.y - backdrop.global_position.y)
	_layout_touch()

func _layout_touch(animate: bool = false) -> void:
	if not is_node_ready(): return
	joystick.modulate.a = float(SaveManager.get_setting("mobile_control_opacity", 0.75))
	var requested := 96.0 * float(SaveManager.get_setting("mobile_control_size", 1.0))
	var right: bool = SaveManager.get_setting("mobile_control_side","left") == "right"
	var bounds: Rect2 = layout.stick_rect(requested, right != _joystick_swapped)
	if bounds.position != _joystick_target or bounds.size != joystick.size:
		_joystick_target = bounds.position
		if _joystick_tween != null: _joystick_tween.kill()
		joystick.reset()
		joystick.position = bounds.position
		joystick.size = bounds.size
		if animate and joystick.visible:
			# A corrupted control swap switches sides immediately. Moving the
			# joystick through the playfield would hide the incoming projectiles.
			var opacity := joystick.modulate.a
			joystick.modulate.a *= 0.4
			_joystick_tween = create_tween()
			_joystick_tween.tween_property(joystick, "modulate:a", opacity, 0.25)
	arena.touch_overlay = Rect2(bounds.position - arena.position, bounds.size) if joystick.visible else Rect2()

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
		var world := get_parent()
		backdrop.present(world.current_room if active and "current_room" in world else null)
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
		var hint := _apply_creator_controls(frame.get("creator_controls",{}).get(str(multiplayer.get_unique_id()),{}),frame.get("personal_arenas",[]))
		if controller.view.get("enemy_state",{}).get("route_variant","") == "pacifist":
			var component := BattleJherome.component(controller.view.get("attack",{}),float(frame.get("attack_elapsed",0)))
			hint = BattleJherome.MERCY.cue(String(component.pattern),float(component.time),component.params)
		if BattleNim.enabled(controller.view.get("attack",{})):
			ui.present_nim_frame(controller.view.attack, float(frame.get("attack_elapsed", 0)))
			var meter := clampf(float(frame.get("nim", {}).get("convergence", 0)), 0, 100)
			hint = "CONVERGENCE %d%% - %s" % [roundi(meter), BattleNim.meter_label(meter)]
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
		# Keep live control warnings clear of arena borders, portraits and vitals.
		if _hint.text != hint:
			_hint.text = hint
			_hint.visible = not hint.is_empty()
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

func _apply_creator_controls(control: Dictionary, personal: Array) -> String:
	for member in controller.view.get("members",[]):
		if int(member.peer_id) == multiplayer.get_unique_id() and int(member.health) <= 0: control = {}
	if NetworkManager.is_disconnecting: control = {}
	var hint := String(control.get("label",""))
	for state in personal:
		if int(state.peer_id) == multiplayer.get_unique_id() and int(state.mode) == 4 and control.get("inverted",false):
			hint = "INVERTED JUMP: PRESS WITH GRAVITY"
	var swapped := bool(control.get("swap",false))
	if swapped != _joystick_swapped:
		_joystick_swapped = swapped
		_layout_touch(true)
	return hint

func _clear_creator_controls() -> void:
	if is_instance_valid(_hint):
		_hint.hide()
		_hint.text = ""
	if _joystick_tween != null: _joystick_tween.kill()
	if _joystick_swapped:
		_joystick_swapped = false
		_layout_touch()
	reset_dodge_touch()
