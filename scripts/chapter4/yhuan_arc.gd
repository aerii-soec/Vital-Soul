extends Node
## Encounter orchestration only. Existing managers own story, cutscenes and battles.
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/yhuan.tres")
const DATA := "res://data/dialogue/chapter4/yhuan/"
var _running := false
var _watch: Timer
var _boss_id := -1
var _title_until := 0
var _title_epoch := -1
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
	NetworkManager.peer_world_ready.connect(_peer_ready)
	SaveManager.campaign_loaded.connect(_campaign_loaded)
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
	if room == "LastlightDistrict" and not StoryManager.get_global("yhuan_route_started",false):
		_run.call_deferred(steps("opening.json",{"yhuan_route_started":true}))
		_running = true
	elif room == "HollowStage":
		if StoryManager.get_global("yhuan_boss_complete",false) and not StoryManager.get_global("yhuan_post_battle_seen",false):
			var killed: bool = StoryManager.get_global("yhuan_boss_outcome","") == "killed"
			_run.call_deferred(steps("after_dead.json" if killed else "after_alive.json",{"yhuan_post_battle_seen":true,"yhuan_pulse_open":true}))
			_running = true
		elif not StoryManager.get_global("yhuan_met",false): request_encounter()
	elif room == "WaitingPulse" and StoryManager.get_global("yhuan_boss_complete",false) and not StoryManager.get_global("chapter_4_complete",false):
		_running = true
		_complete_chapter.call_deferred()

func _run(sequence: Array[Dictionary]) -> void:
	if await cinematic.run(sequence):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func request_encounter() -> bool:
	if not _idle() or world.current_room.room_id != &"HollowStage" or StoryManager.get_global("yhuan_boss_complete",false): return false
	for key in ["yhuan_clock_complete","yhuan_house_complete","yhuan_music_complete"]:
		if not StoryManager.get_global(key,false): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	if not StoryManager.get_global("yhuan_met",false): _introduce.call_deferred()
	else: _confront.call_deferred()
	return true
func _introduce() -> void:
	var sequence: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"wait","seconds":1.5},{"kind":"effect","actor":"Objects/Yhuan/Visual","level":1},{"kind":"wait","seconds":0.7},{"kind":"dialogue","file":DATA + "introduction.json"},{"kind":"flags","values":{"yhuan_met":true}}]
	await _run(sequence)
func _confront() -> void:
	var retry := bool(StoryManager.get_global("yhuan_confrontation_seen",false))
	var sequence := steps("retry.json" if retry else "confrontation.json",{"yhuan_confrontation_seen":true})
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

func _complete_chapter() -> void:
	var sequence := steps("analysis.json",{})
	sequence.append({"kind":"wait","seconds":1.8})
	sequence.append({"kind":"dialogue","file":DATA + "waiting.json"})
	if StoryManager.get_global("yhuan_boss_outcome","") != "killed": sequence.append({"kind":"dialogue","file":DATA + "analysis_alive.json"})
	sequence.append({"kind":"dialogue","file":DATA + "chapter5_hook.json"})
	sequence.append({"kind":"flags","values":{"fractures_pulse_waiting_for_vital":true,"chapter_4_complete":true,"chapter_5_unlocked":true,"chapter_4_completion_seen":true}})
	if await cinematic.run(sequence):
		if not _available(): return
		_title_until = Time.get_ticks_msec() + 3200
		_title_epoch = world.room_epoch
		for peer in world.loaded_peer_ids():
			if peer != 1: _title.rpc_id(peer,_title_epoch)
		_title(_title_epoch)
		await get_tree().create_timer(3.2,false).timeout
		if not _available(): return
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _peer_ready(peer: int) -> void:
	if _available() and multiplayer.is_server() and Time.get_ticks_msec() < _title_until and world.room_epoch == _title_epoch:
		_title.rpc_id(peer,_title_epoch)
@rpc("authority","call_remote","reliable")
func _title(epoch: int) -> void:
	if _available() and world.room_epoch == epoch: $Title.show_chapter("CHAPTER 4 COMPLETE")
func _campaign_loaded() -> void:
	_boss_id = -1
	_title_until = 0
	_running = false
