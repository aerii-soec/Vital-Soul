extends CanvasLayer
## Scene composition, layout and visual state only; battle rules live in Controller.
@onready var controller: Node = $Controller
@onready var arena: Control = $Screen/SafeArea/Layout/BattleArena
@onready var ui: Control = $Screen/SafeArea/Layout/BattleUI
@onready var joystick: Control = $Screen/SafeArea/Layout/BattleArena/Joystick
func _ready() -> void:
	controller.state_changed.connect(_present)
	controller.positions_changed.connect(_positions)
	get_tree().root.focus_exited.connect(reset_dodge_touch)
	_present(controller.view)
func _present(state: Dictionary) -> void:
	$Screen.visible = state.get("active", false)
	ui.present(state)
	if not $Screen.visible:
		reset_dodge_touch()
		var focused := get_viewport().gui_get_focus_owner()
		if focused != null and $Screen.is_ancestor_of(focused): focused.release_focus()
		return
	arena.present(state.members)
	var participating := false
	for member in state.members:
		if int(member.peer_id) == multiplayer.get_unique_id() and int(member.health) > 0: participating = true
	var debug := "--touch-controls" in OS.get_cmdline_user_args()
	for overlay in get_tree().get_nodes_in_group("local_touch_controls"):
		if overlay.debug_show_controls: debug = true
	joystick.debug_mouse_enabled = debug
	joystick.visible = int(state.phase) == BattleModel.Phase.DODGE and participating and (debug or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available())
	_positions(controller.soul_frame)
func _positions(frame: Dictionary) -> void:
	if not controller.is_active() or not frame.has("battle_id") or int(controller.view.phase) != BattleModel.Phase.DODGE: return
	if int(frame.battle_id) == int(controller.view.battle_id) and int(frame.turn) == int(controller.view.turn): arena.apply_positions(frame.positions)
func get_dodge_touch_vector() -> Vector2:
	return joystick.movement_vector if joystick.is_visible_in_tree() else Vector2.ZERO
func reset_dodge_touch() -> void:
	if is_node_ready(): joystick.reset()
