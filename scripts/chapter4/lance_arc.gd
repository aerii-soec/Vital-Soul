extends Node
## Chapter 4 content only. Existing managers own battles, saves and network state.
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/lance.tres")
const SEQUENCES := preload("res://scripts/chapter4/lance_sequences.gd")
const DATA := "res://data/dialogue/chapter4/lance/"
var _running := false
var _boss_id := -1
var _watch: Timer
var _title_until := 0
var _title_epoch := -1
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
	SaveManager.campaign_loaded.connect(_campaign_loaded)
	NetworkManager.peer_world_ready.connect(_peer_ready)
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
	var room := String(world.current_room.room_id)
	if room == "FractureLine" and not StoryManager.get_global("chapter_4_started",false) and _idle():
		_running = true
		_opening.call_deferred()
	elif room == "LanceCourt":
		if StoryManager.get_global("lance_boss_complete",false):
			if not StoryManager.get_global("lance_post_battle_seen",false):
				_running = true
				_post_battle.call_deferred()
		elif not StoryManager.get_global("lance_met",false): request_encounter()
	elif room == "PulseAnalysis" and StoryManager.get_global("lance_boss_complete",false) and not StoryManager.get_global("lance_regional_analysis",false) and _idle():
		_running = true
		_analysis.call_deferred()
func _analysis() -> void:
	if await cinematic.run(SEQUENCES.analysis()):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _show_title() -> void:
	if not _available() or not multiplayer.is_server(): return
	StoryManager.set_global("chapter_4_title_seen",true)
	_title_until = Time.get_ticks_msec() + 3200
	_title_epoch = world.room_epoch
	for peer in world.loaded_peer_ids():
		if peer != 1: _title.rpc_id(peer,world.room_epoch)
	_title(world.room_epoch)
func _peer_ready(peer_id: int) -> void:
	if _available() and multiplayer.is_server() and Time.get_ticks_msec() < _title_until and world.room_epoch == _title_epoch:
		_title.rpc_id(peer_id,_title_epoch)
@rpc("authority","call_remote","reliable")
func _title(epoch: int) -> void:
	if _available() and world.room_epoch == epoch: $Title.show_chapter("CHAPTER 4")
func _opening() -> void:
	if await cinematic.run(SEQUENCES.opening()):
		var epoch: int = world.room_epoch
		if not StoryManager.get_global("chapter_4_title_seen",false): _show_title()
		await get_tree().create_timer(3.2,false).timeout
		if not _available() or world.room_epoch != epoch: return
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func request_encounter() -> bool:
	if not _idle() or StoryManager.get_global("lance_boss_complete",false): return false
	var room := String(world.current_room.room_id)
	if room != "LanceCourt" or not StoryManager.get_global("lance_hold_complete",false): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	if not StoryManager.get_global("lance_met",false): _introduction.call_deferred()
	else: _confront.call_deferred()
	return true
func _introduction() -> void:
	if await cinematic.run(SEQUENCES.introduction()):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _confront() -> void:
	if not await cinematic.run(SEQUENCES.confrontation(bool(StoryManager.get_global("lance_confrontation_seen",false)))):
		_running = false
		return
	if not _available(): return
	world.battle.controller.enemy = BOSS
	if world.battle.controller.begin():
		_boss_id = world.battle.controller.battle_id
		cinematic.finish(true)
	else: cinematic.abort()
	_running = false
func _battle_finished(id: int,outcome: String) -> void:
	if not _available() or not multiplayer.is_server() or id != _boss_id: return
	_boss_id = -1
	if outcome not in ["peaceful","killed","victory"]: cinematic.finish()
func _post_battle() -> void:
	if await cinematic.run(SEQUENCES.after_battle(String(StoryManager.get_global("lance_boss_outcome","")))):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()

func _campaign_loaded() -> void:
	_boss_id = -1
	_title_until = 0
	_reconcile.call_deferred()
