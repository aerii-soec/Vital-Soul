extends Node
## Encounter orchestration only. Existing managers own story, cutscenes and battles.
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/yael.tres")
const DATA := "res://data/dialogue/chapter4/yael/"
var _running := false
var _watch: Timer
var _boss_id := -1
@onready var world: Node = get_parent()
@onready var cinematic: CutsceneDirector = world.get_node("CutsceneDirector")
func _ready() -> void:
	_watch = Timer.new()
	_watch.wait_time = 0.35
	add_child(_watch)
	_watch.timeout.connect(_reconcile)
	_watch.start()
	_bind.call_deferred()
func _bind() -> void:
	if not is_inside_tree(): return
	world.battle.controller.battle_finished.connect(_battle_finished)
func _battle_finished(id: int, _outcome: String) -> void:
	if not _available() or not multiplayer.is_server() or id != _boss_id: return
	_boss_id = -1
	cinematic.finish()
func _available() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and multiplayer != null and not NetworkManager.is_disconnecting and is_instance_valid(world) and is_instance_valid(world.current_room)
func _idle() -> bool:
	return _available() and multiplayer.is_server() and not _running and not world.transitions.busy and not SaveManager.is_loading_campaign() and not cinematic.blocks_checkpoint() and not world.battle.controller.is_active() and not DialogueManager.current_view().get("active",false) and not ChoiceManager.is_choice_active()
func steps(file: String, flags: Dictionary) -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"dialogue","file":DATA + file},{"kind":"flags","values":flags}]
func _reconcile() -> void:
	if not _idle(): return
	if world.get_node("ArrivalDirector").startup_pending or not world.offline_mode and not NetworkManager.simulation_started: return
	var room := String(world.current_room.room_id)
	if room == "StillfallBasin" and not StoryManager.get_global("yael_route_started",false):
		_run.call_deferred(steps("opening.json",{"yael_route_started":true}))
		_running = true
	elif room == "YaelHollow":
		if StoryManager.get_global("yael_boss_complete",false) and not StoryManager.get_global("yael_post_battle_seen",false):
			var killed: bool = StoryManager.get_global("yael_boss_outcome","") == "killed"
			_run.call_deferred(steps("after_dead.json" if killed else "after_alive.json",{"yael_post_battle_seen":true,"yael_node_open":true,"yael_portal_help_available":not killed}))
			_running = true
		elif not StoryManager.get_global("yael_met",false): request_encounter()
	elif room == "DormantNode" and StoryManager.get_global("yael_boss_complete",false) and not StoryManager.get_global("yael_dormant_analysis",false):
		var sequence := steps("analysis.json",{})
		if StoryManager.get_global("yael_boss_outcome","") != "killed": sequence.append({"kind":"dialogue","file":DATA + "analysis_alive.json"})
		sequence.append({"kind":"dialogue","file":DATA + "yhuan_hook.json"})
		sequence.append({"kind":"flags","values":{"yael_dormant_analysis":true,"fractures_vital_required_signature_discovered":true,"yhuan_route_unlocked":true}})
		_running = true
		_run.call_deferred(sequence)
func _run(sequence: Array[Dictionary]) -> void:
	if await cinematic.run(sequence):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func request_encounter() -> bool:
	if not _idle() or world.current_room.room_id != &"YaelHollow" or StoryManager.get_global("yael_boss_complete",false): return false
	for key in ["yael_puzzle_1_complete","yael_puzzle_2_complete","yael_puzzle_3_complete"]:
		if not StoryManager.get_global(key,false): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	if not StoryManager.get_global("yael_met",false): _introduce.call_deferred()
	else: _confront.call_deferred()
	return true
func _introduce() -> void:
	var sequence: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"wait","seconds":1.5},{"kind":"dialogue","file":DATA + "introduction.json"},{"kind":"flags","values":{"yael_met":true}}]
	await _run(sequence)
func _confront() -> void:
	var retry := bool(StoryManager.get_global("yael_confrontation_seen",false))
	var sequence := steps("retry.json" if retry else "confrontation.json",{"yael_confrontation_seen":true})
	sequence.append({"kind":"fade","out":true})
	if not await cinematic.run(sequence):
		_running = false
		return
	if not _available(): return
	world.battle.controller.enemy = BOSS
	if world.battle.controller.begin():
		_boss_id = world.battle.controller.battle_id
		cinematic.finish(true)
	else: cinematic.abort()
	_running = false
func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()
