extends CanvasLayer
## Scene composition, layout and visual state only; battle rules live in Controller.
@onready var controller: Node = $Controller
@onready var arena: Control = $Screen/SafeArea/Layout/BattleArena
@onready var ui: Control = $Screen/SafeArea/Layout/BattleUI
@onready var joystick: Control = $Screen/SafeArea/Layout/BattleArena/Joystick
var _local_health: int = -1
var _health_battle: int = -1
var _audio_battle: int = -1
var _audio_phase: int = -1
func _ready() -> void:
	add_to_group("battle_mobile_view")
	SaveManager.setting_changed.connect(_setting_changed)
	controller.state_changed.connect(_present)
	controller.positions_changed.connect(_positions)
	get_tree().root.focus_exited.connect(reset_dodge_touch)
	_present(controller.view)
	joystick.visibility_changed.connect(_layout_touch)
	arena.resized.connect(_layout_touch)
	_layout_touch()

func _setting_changed(key: String, _value: Variant) -> void:
	if key.begins_with("mobile_control_"): _layout_touch()

func _layout_touch() -> void:
	if not is_node_ready(): return
	joystick.modulate.a = float(SaveManager.get_setting("mobile_control_opacity", 0.75))
	var extent := minf(96.0 * float(SaveManager.get_setting("mobile_control_size", 1.0)), maxf(56, arena.size.y - 8))
	joystick.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	joystick.size = Vector2.ONE * extent
	joystick.position = Vector2(4, maxf(4, arena.size.y - extent - 4))
	arena.touch_reserved_width = extent + 16 if joystick.visible else 0.0
	arena._on_resize()
func _present(state: Dictionary) -> void:
	AudioManager.present_battle(bool(state.get("active", false)), controller.enemy.battle_music if controller.enemy != null else null)
	if state.get("active", false):
		var id := int(state.battle_id)
		var phase := int(state.phase)
		var first_snapshot := _audio_battle != id
		if first_snapshot and phase == BattleModel.Phase.START: AudioManager.play_event(&"battle_start")
		elif not first_snapshot and phase != _audio_phase:
			if phase == BattleModel.Phase.ENEMY_ATTACK: AudioManager.play_event(&"battle_enemy_attack")
			elif phase == BattleModel.Phase.END: AudioManager.play_event(&"battle_end")
		_audio_battle = id
		_audio_phase = phase
	$Screen.visible = state.get("active", false)
	arena.set_battle_visible($Screen.visible)
	ui.present(state)
	$Screen/SafeArea/Layout/EnemyPresentation.present(controller.enemy, bool(state.get("enemy_friendly", false)))
	if not $Screen.visible:
		arena.clear_attack()
		reset_dodge_touch()
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and $Screen.is_ancestor_of(focused): focused.release_focus()
		return
	arena.present(state.members)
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
			if _health_battle == int(state.battle_id) and _local_health > int(member.health):
				AudioManager.play_event(&"battle_damage")
				get_tree().call_group("local_input_gate", "damage_haptic")
			_health_battle = int(state.battle_id)
			_local_health = int(member.health)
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
		arena.apply_positions(
			frame.positions
		)

		arena.sync_attack_elapsed(
			float(
				frame.get(
					"attack_elapsed",
					0.0
				)
			)
		)
func get_dodge_touch_vector() -> Vector2:
	for gate in get_tree().get_nodes_in_group("local_input_gate"):
		if gate.blocks_input(): return Vector2.ZERO
	return joystick.movement_vector if joystick.is_visible_in_tree() else Vector2.ZERO
func reset_dodge_touch() -> void:
	if is_node_ready(): joystick.reset()
