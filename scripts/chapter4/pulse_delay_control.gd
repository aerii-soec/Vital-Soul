@tool
extends Interactable
const Art := preload("res://scripts/art/room_art.gd")
var _feedback: Node2D
## Delayed mechanisms use the existing host room transaction path.
@export_enum("Auto:-1","Platform:0","Gravity:1","Rest:2") var control: int = -1
@export_range(-1,3) var index: int = -1
const DEFAULT_BINDINGS := {
	"deferred_causeway_console_0":Vector2i(0,0),
	"deferred_causeway_console_1":Vector2i(0,1),
	"deferred_causeway_console_2":Vector2i(0,2),
	"deferred_causeway_console_3":Vector2i(0,3),
	"gravity_garden_gravity_0":Vector2i(1,0),
	"gravity_garden_gravity_1":Vector2i(1,1),
	"gravity_garden_gravity_2":Vector2i(1,2),
	"gravity_garden_gravity_3":Vector2i(1,3),
	"rest_station_rest_0":Vector2i(2,0),
	"rest_station_rest_1":Vector2i(2,1),
	"rest_station_rest_2":Vector2i(2,2),
}
func resolved_binding() -> Vector2i:
	var fallback: Vector2i = DEFAULT_BINDINGS.get(String(interaction_id),Vector2i(-1,-1))
	return Vector2i(control if control >= 0 else fallback.x,index if index >= 0 else fallback.y)
func get_prompt(_actor: PlayerController) -> String:
	var binding := resolved_binding()
	if binding.x == 0: return "Queue Platform %d" % (binding.y + 1)
	if binding.x == 1 and binding.y in range(4): return "Set gravity " + ["DOWN","LEFT","UP","RIGHT"][binding.y]
	if binding.x == 2 and binding.y in range(3): return "Wake component " + ["A","B","C"][binding.y]
	return interaction_prompt
func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	if not Engine.is_editor_hint() and resolved_binding().y >= 0 and resolved_binding().x >= 0:
		_feedback = preload("res://scripts/art/puzzle_response.gd").new()
		StoryManager.state_changed.connect(_visual_changed)
		_visual_changed(0)


func execute_authoritative(_context: InteractionContext) -> InteractionResult:
	if multiplayer == null or not multiplayer.is_server(): return InteractionResult.rejected()
	var binding := resolved_binding()
	var kind := binding.x
	var slot := binding.y
	if kind < 0 or kind > 2 or slot < 0 or slot > (2 if kind == 2 else 3): return InteractionResult.rejected("This mechanism needs a valid control binding.")
	var clock := int(StoryManager.get_global("yael_dormant_clock",0))
	if kind == 0:
		if StoryManager.get_global("yael_puzzle_1_complete",false): return InteractionResult.accepted("The causeway is locked safely in place.")
		var key := "yael_platform_due_%d" % slot
		if int(StoryManager.get_global(key,0)) > 0: return InteractionResult.rejected("DELAYED RESPONSE: already queued. Wait for the pulse.")
		StoryManager.set_global(key,clock + 3)
	elif kind == 1:
		if StoryManager.get_global("yael_puzzle_2_complete",false): return InteractionResult.accepted("All four fragments are docked. The route is stable.")
		if int(StoryManager.get_global("yael_gravity_due",0)) > 0: return InteractionResult.rejected("DELAYED RESPONSE: gravity shift already queued.")
		StoryManager.update_variables({"yael_gravity_pending":slot,"yael_gravity_due":clock + 3})
	else:
		if StoryManager.get_global("yael_puzzle_3_complete",false): return InteractionResult.accepted("RESTORED. The systems carry the route together.")
		var key := "yael_fatigue_%d" % mini(slot,2)
		var fatigue := int(StoryManager.get_global(key,0))
		if fatigue >= 80: return InteractionResult.rejected("SLEEPING: let this component rest. Use a different one.")
		var active := int(StoryManager.get_global("yael_rest_active",-1))
		# Repeated waking has a cost, including spam within one host clock tick.
		var penalty := 22 if active == slot else 8
		StoryManager.update_variables({key:mini(100,fatigue + penalty),"yael_rest_active":slot,"yael_rest_used_mask":int(StoryManager.get_global("yael_rest_used_mask",0)) | (1 << slot)})
		SaveManager.request_autosave()
		return InteractionResult.accepted("Component %s is awake. Rotate A/B/C to let each one rest. Repeated waking raises fatigue." % ["A", "B", "C"][slot])
	SaveManager.request_autosave()
	return InteractionResult.accepted("DELAYED RESPONSE: 3 active seconds. The marked mechanism will move; no further input needed.")


func _read(key: String, fallback: Variant) -> Variant:
	return fallback if Engine.is_editor_hint() else StoryManager.get_global(key, fallback)


func _due(binding: Vector2i) -> int:
	if binding.x == 0:
		return int(_read("yael_platform_due_%d" % binding.y, 0))
	if binding.x == 1 and int(_read("yael_gravity_pending", -1)) == binding.y:
		return int(_read("yael_gravity_due", 0))
	return 0


func _docked(binding: Vector2i) -> bool:
	var key := "yael_platform_mask" if binding.x == 0 else "yael_gravity_docked"
	return bool(int(_read(key, 0)) & (1 << binding.y))


func _visual_changed(_revision: int) -> void:
	var binding := resolved_binding()
	if binding.x == 2:
		var powered := int(_read("yael_rest_active", -1)) == binding.y
		var restored := bool(int(_read("yael_restored_mask", 0)) & (1 << binding.y))
		_feedback.observe(self, Vector2i(int(powered), int(restored)), &"holy-cast" if restored else &"attack-glint", Vector2(0, -13))
	elif binding.x >= 0:
		var queued := _due(binding) > 0
		_feedback.observe(self, Vector2i(int(queued), int(_docked(binding))),
				&"attack-glint" if queued else &"star-burst-pickup", Vector2(0, -14))
	queue_redraw()


func _draw() -> void:
	var binding := resolved_binding()
	if binding.y < 0 or binding.x < 0:
		return
	var slot := binding.y
	Art.shadow(self, 0, 1, 43)
	if binding.x == 2:
		_component(mini(slot, 2))
		return
	var due := _due(binding)
	var docked := _docked(binding)
	var tint := MidnightUI.GOLD if due > 0 else MidnightUI.MINT if docked else MidnightUI.PAPER
	var label: String = str(slot + 1) if binding.x == 0 else ["Down", "Left", "Up", "Right"][slot]
	Art.place(self, Art.DOCK, 0, 1, 39, 19)
	if binding.x == 0:
		Art.place(self, Art.CRYSTAL if docked else Art.HOURGLASS, 0, -8, 21, 27, tint)
	else:
		var angle: float = [PI, -PI / 2.0, 0.0, PI / 2.0][slot]
		Art.turn(self, Art.COMPASS, Vector2(0, -21), angle, 33, 33, tint)
	if due > 0:
		var remaining := maxi(0, due - int(_read("yael_dormant_clock", 0)))
		label += " / %ds" % remaining
		Art.light(self, Vector2(0, -18), 53, 52, Art.HONEY)
	elif docked:
		Art.light(self, Vector2(0, -20), 49, 47, Color(tint, 0.44))
	Art.plaque(self, label, Vector2(0, -49), tint, due > 0 or docked)


func _component(slot: int) -> void:
	var fatigue := int(_read("yael_fatigue_%d" % slot, 0))
	var active := int(_read("yael_rest_active", -1)) == slot
	var restored := bool(int(_read("yael_restored_mask", 0)) & (1 << slot))
	var tag := "Rest" if fatigue else "Ready"
	if active:
		tag = "Tired" if fatigue >= 60 else "Awake"
	if fatigue >= 80:
		tag = "Sleep"
	if restored and fatigue == 0:
		tag = "Renewed"
	var tint := MidnightUI.CORAL if fatigue >= 80 else MidnightUI.GOLD if active else MidnightUI.MINT if restored else MidnightUI.PAPER
	var letter: String = ["A", "B", "C"][slot]
	Art.place(self, Art.DOCK, 0, 1, 44, 20)
	var image: int = [Art.FORK, Art.COIL, Art.WING_KEY][slot]
	Art.place(self, image, 0, -7, 33, 36, tint if active or fatigue >= 80 else Color.WHITE)
	if active or restored:
		Art.light(self, Vector2(0, -18), 54, 52, Color(tint, 0.46))
	Art.plaque(self, "%s %d%%" % [letter, fatigue], Vector2(0, -78), tint, active)
	Art.plaque(self, tag, Vector2(0, -56), tint)
