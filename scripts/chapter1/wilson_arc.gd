extends Node
## Chapter content orchestration using the existing shared cinematic/battle stack.
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/wilson.tres")
const SEQUENCES := preload("res://scripts/chapter1/wilson_sequences.gd")
var _running := false
var _boss_id := -1
var _watch: Timer
@onready var world: Node = get_parent()
@onready var cinematic: CutsceneDirector = world.get_node("CutsceneDirector")
func _ready() -> void:
	_watch = Timer.new()
	_watch.wait_time = 0.3
	add_child(_watch)
	_watch.timeout.connect(_reconcile)
	_bind.call_deferred()
func _bind() -> void:
	if not is_inside_tree(): return
	world.battle.controller.battle_finished.connect(_battle_finished)
	world.battle.controller.state_changed.connect(func(_view: Dictionary) -> void: _reconcile.call_deferred())
	SaveManager.campaign_loaded.connect(func() -> void: _boss_id = -1; _reconcile.call_deferred())
	_watch.start()
func _available() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and is_instance_valid(world) and is_instance_valid(world.current_room) and multiplayer != null and not NetworkManager.is_disconnecting
func _idle() -> bool:
	return _available() and multiplayer.is_server() and not _running and not cinematic.blocks_checkpoint() and not world.transitions.busy and not SaveManager.is_loading_campaign() and not world.battle.controller.is_active() and not DialogueManager.current_view().get("active",false) and not ChoiceManager.is_choice_active()
func _reconcile() -> void:
	if not _available() or not multiplayer.is_server() or _running: return
	if world.get_node("ArrivalDirector").startup_pending or SaveManager.is_loading_campaign() or world.transitions.busy: return
	if not world.offline_mode and not NetworkManager.simulation_started: return
	if world.battle.controller.is_active() or DialogueManager.current_view().get("active",false) or ChoiceManager.is_choice_active() or cinematic.active: return
	var id := String(world.current_room.room_id)
	if id == "PulseworksLane" and not StoryManager.get_global("wilson_route_started"):
		if DialogueManager.start_shared("res://data/dialogue/chapter1/wilson_route_arrival.json",1): StoryManager.set_global("wilson_route_started",true)
	if id == "WilsonBasement" and StoryManager.get_global("wilson_boss_complete"):
		if not StoryManager.get_global("wilson_post_battle_seen"):
			_running = true
			_post_battle.call_deferred()
		return
	if id not in ["WilsonWorkshop","WilsonBasement"]: return
	if id == "WilsonWorkshop" and StoryManager.get_global("wilson_scan_complete"): return
	var actor := world.current_room.get_node("Objects/Wilson") as Node2D
	for player in world.players.get_children():
		if player.peer_id in world.loaded_peer_ids() and player.global_position.distance_squared_to(actor.global_position) < 68.0 * 68.0:
			request_encounter()
			return
func request_encounter() -> bool:
	if not _idle(): return false
	var id := String(world.current_room.room_id)
	if id not in ["WilsonWorkshop","WilsonBasement"] or StoryManager.get_global("wilson_boss_complete"): return false
	if not StoryManager.get_global("wilson_workshop_calibration_complete"): return false
	if id == "WilsonWorkshop" and StoryManager.get_global("wilson_scan_complete"):
		return DialogueManager.start_shared("res://data/dialogue/chapter1/wilson_preparation.json",1)
	if id == "WilsonBasement" and not StoryManager.get_global("wilson_scan_complete"): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	if id == "WilsonWorkshop": _introduce.call_deferred()
	else: _confront.call_deferred()
	return true
func _introduce() -> void:
	if await cinematic.run(SEQUENCES.introduction()):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _confront() -> void:
	if not await cinematic.run(SEQUENCES.confrontation(bool(StoryManager.get_global("wilson_confrontation_seen")))):
		_running = false
		return
	if not _available(): return
	world.battle.controller.enemy = BOSS
	if world.battle.controller.begin():
		_boss_id = world.battle.controller.battle_id
		cinematic.finish(true)
	else: cinematic.abort()
	_running = false
func _battle_finished(id: int, outcome: String) -> void:
	if not _available() or not multiplayer.is_server() or id != _boss_id: return
	_boss_id = -1
	# Controller committed killed/peaceful before signaling. Preserve the post guard.
	if outcome not in ["peaceful","killed","victory"]:
		_running = true
		_cleanup_failure.call_deferred()
func _cleanup_failure() -> void:
	if _available():
		var steps: Array[Dictionary] = [{"kind":"effect","actor":"Objects/ContainmentField/Visual","level":0},{"kind":"effect","actor":"Objects/Terminal/Visual","level":0}]
		await cinematic.run(steps)
		if _available(): cinematic.finish()
	_running = false
func _post_battle() -> void:
	if not _available(): return
	if await cinematic.run(SEQUENCES.after_battle(String(StoryManager.get_global("wilson_boss_outcome")))):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()
