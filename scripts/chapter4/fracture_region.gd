extends Node
## One host timer across Chapter 4 rooms. Saved scalar clock, not Memory Layer.
@onready var world: Node = get_parent()
var _timer: Timer
func _ready() -> void:
	_timer = Timer.new()
	_timer.wait_time = 1.0
	add_child(_timer)
	_timer.timeout.connect(_tick)
	_timer.start()
func _tick() -> void:
	if not is_inside_tree() or multiplayer == null or not multiplayer.is_server() or NetworkManager.is_disconnecting: return
	if not is_instance_valid(world.current_room) or not String(world.current_room.room_id) in ["FractureLine","FractureBridge","EmergencyHub","MainRepairRoad","ServiceConduit","OldScaffold","StabilizerYard","LanceCourt","PulseAnalysis","YaelApproach"]: return
	if SaveManager.is_loading_campaign() or world.transitions.busy or world.battle.controller.is_active() or world.get_node("CutsceneDirector").blocks_checkpoint() or DialogueManager.current_view().get("active",false) or ChoiceManager.is_choice_active(): return
	var clock := int(StoryManager.get_global("lance_fracture_clock",0)) + 1
	var phase := clock % 30
	var critical := phase >= 18 and phase < 24
	var changes := {"lance_fracture_clock":clock,"lance_fracture_state":2 if critical else 1 if phase >= 12 and phase < 24 else 0}
	var room := String(world.current_room.room_id)
	if room == "FractureBridge":
		var mask := int(StoryManager.get_global("lance_bridge_anchors",0))
		if critical and mask != 0: changes["lance_bridge_cycle_held"] = true

	if room == "StabilizerYard" and StoryManager.get_global("lance_hold_started",false) and not StoryManager.get_global("lance_hold_complete",false):
		var progress := int(StoryManager.get_global("lance_hold_progress",0))
		var valid := true
		for key in ["lance_foundation","lance_flow","lance_relay"]:
			if int(StoryManager.get_global(key,70)) <= 0: valid = false
		if clock % 5 == 0:
			var key: String = ["lance_foundation","lance_flow","lance_relay"][floori(clock / 5.0) % 3]
			changes[key] = maxi(0,int(StoryManager.get_global(key,70)) - (10 if critical else 5))
		if valid: changes["lance_hold_progress"] = progress + 1
		if progress + 1 >= 150 and valid: changes["lance_hold_complete"] = true
	StoryManager.update_variables(changes)
	if clock % 15 == 0: SaveManager.request_autosave()
func _exit_tree() -> void:
	if is_instance_valid(_timer): _timer.stop()

func _physics_process(_delta: float) -> void:
	if not is_inside_tree() or multiplayer == null or not multiplayer.is_server() or NetworkManager.is_disconnecting or not is_instance_valid(world.current_room): return
	if world.current_room.room_id != &"FractureBridge" or world.transitions.busy or world.get_node("CutsceneDirector").blocks_checkpoint() or SaveManager.is_loading_campaign(): return
	var critical := int(StoryManager.get_global("lance_fracture_state",0)) == 2
	var mask := int(StoryManager.get_global("lance_bridge_anchors",0))
	for player in world.players.get_children():
		var position: Vector2 = player.global_position
		var segment := clampi(floori((position.x - 190) / 60),0,3)
		if critical and position.x >= 190 and position.x <= 430 and not mask & (1 << segment):
			world.apply_arrivals({str(player.peer_id):{"position":Vector2(160,200),"facing":Vector2.RIGHT}})
		elif position.x > 460 and StoryManager.get_global("lance_bridge_cycle_held",false) and not StoryManager.get_global("lance_bridge_complete",false):
			StoryManager.set_global("lance_bridge_complete",true)
			SaveManager.request_autosave()
