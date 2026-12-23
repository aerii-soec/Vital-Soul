@tool
extends Interactable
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
	if not Engine.is_editor_hint(): StoryManager.state_changed.connect(func(_revision: int) -> void: queue_redraw())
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
		return InteractionResult.accepted("WAKE: %s. Rotate A/B/C, then leave them alone to recover. Repeated waking raises fatigue." % display_name)
	SaveManager.request_autosave()
	return InteractionResult.accepted("DELAYED RESPONSE: 3 active seconds. The marked mechanism will move; no further input needed.")
func _draw() -> void:
	var binding := resolved_binding()
	var kind := binding.x
	var slot := clampi(binding.y,0,3)
	draw_rect(Rect2(-12,-23,24,25),Color("333242"))
	draw_rect(Rect2(-9,-20,18,12),Color("8c8fb6"),false,2)
	var text := str(slot + 1)
	if kind == 1: text = ["D","L","U","R"][slot]
	if kind == 2: text = ["A","B","C"][mini(slot,2)]
	draw_string(ThemeDB.fallback_font,Vector2(-4,-10),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("e0d3ed"))
	if Engine.is_editor_hint(): return
	var clock := int(StoryManager.get_global("yael_dormant_clock",0))
	var due := int(StoryManager.get_global("yael_platform_due_%d" % slot,0)) if kind == 0 else int(StoryManager.get_global("yael_gravity_due",0)) if kind == 1 else 0
	if due > 0: draw_string(ThemeDB.fallback_font,Vector2(-28,-31),"DELAY %ds" % maxi(0,due - clock),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("c1d9df"))
	if kind == 2:
		var fatigue := int(StoryManager.get_global("yael_fatigue_%d" % mini(slot,2),0))
		var active := int(StoryManager.get_global("yael_rest_active",-1)) == slot
		var restored := bool(int(StoryManager.get_global("yael_restored_mask",0)) & (1 << slot))
		var state := "WAKE" if active and fatigue < 60 else "TIRED" if active else "RESTORED" if restored and fatigue == 0 else "SLEEPING"
		draw_string(ThemeDB.fallback_font,Vector2(-25,-31),state,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("c1d9df"))
		draw_rect(Rect2(-12,5,24,3),Color("242536"))
		draw_rect(Rect2(-12,5,fatigue * 0.24,3),Color("b6a0ce"))
