extends Node
## Host-only active-time clock. Scalar story values survive save/load and late join.
const ROOMS := ["StillfallBasin","DeferredCauseway","GravityGarden","RestStation","QuietGravity","YaelHollow","DormantNode","YhuanApproach"]
var _timer: Timer
@onready var world: Node = get_parent()
func _ready() -> void:
	_timer = Timer.new()
	_timer.wait_time = 1
	add_child(_timer)
	_timer.timeout.connect(_tick)
	_timer.start()
func _tick() -> void:
	if not is_inside_tree() or multiplayer == null or not multiplayer.is_server() or NetworkManager.is_disconnecting: return
	if not is_instance_valid(world.current_room) or String(world.current_room.room_id) not in ROOMS: return
	if world.transitions.busy or SaveManager.is_loading_campaign() or world.battle.controller.is_active() or world.get_node("CutsceneDirector").blocks_checkpoint() or DialogueManager.current_view().get("active",false) or ChoiceManager.is_choice_active(): return
	var clock := int(StoryManager.get_global("yael_dormant_clock",0)) + 1
	var changes := {"yael_dormant_clock":clock,"yael_fracture_state":2 if clock % 36 >= 27 else 1 if clock % 36 >= 16 else 0}
	var mask := int(StoryManager.get_global("yael_platform_mask",0))
	for index in range(4):
		var key := "yael_platform_due_%d" % index
		var due := int(StoryManager.get_global(key,0))
		if due > 0 and clock >= due:
			mask ^= 1 << index
			changes[key] = 0
	changes["yael_platform_mask"] = mask
	if mask == 15: changes["yael_puzzle_1_complete"] = true
	var gravity_due := int(StoryManager.get_global("yael_gravity_due",0))
	if gravity_due > 0 and clock >= gravity_due:
		var direction := int(StoryManager.get_global("yael_gravity_pending",0))
		changes["yael_gravity_direction"] = direction
		changes["yael_gravity_due"] = 0
		var docked := int(StoryManager.get_global("yael_gravity_docked",0)) | (1 << direction)
		changes["yael_gravity_docked"] = docked
		if docked == 15: changes["yael_puzzle_2_complete"] = true
	if world.current_room.room_id == &"RestStation" and not StoryManager.get_global("yael_puzzle_3_complete",false):
		var active := int(StoryManager.get_global("yael_rest_active",-1))
		var restored := int(StoryManager.get_global("yael_restored_mask",0))
		var used := int(StoryManager.get_global("yael_rest_used_mask",0))
		for index in range(3):
			var key := "yael_fatigue_%d" % index
			var before := int(StoryManager.get_global(key,0))
			var fatigue := clampi(before + (12 if active == index else -8),0,100)
			changes[key] = fatigue
			if fatigue == 0 and used & (1 << index): restored |= 1 << index
			if active == index and fatigue >= 100: changes["yael_rest_active"] = -1
		changes["yael_restored_mask"] = restored
		if active >= 0 and int(StoryManager.get_global("yael_fatigue_%d" % active,0)) < 80:
			changes["yael_rest_power"] = mini(12,int(StoryManager.get_global("yael_rest_power",0)) + 1)
		if int(changes.get("yael_rest_power",StoryManager.get_global("yael_rest_power",0))) >= 12 and restored == 7:
			changes["yael_puzzle_3_complete"] = true
			changes["yael_rest_active"] = -1
	StoryManager.update_variables(changes)
	if clock % 10 == 0 or changes.get("yael_puzzle_1_complete",false) or changes.get("yael_puzzle_2_complete",false) or changes.get("yael_puzzle_3_complete",false): SaveManager.request_autosave()
func _exit_tree() -> void:
	if is_instance_valid(_timer): _timer.stop()
