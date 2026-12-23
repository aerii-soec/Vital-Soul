extends Node
## Chapter 2 content only. Existing managers own battles, saves and network state.
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/janella.tres")
const SEQUENCES := preload("res://scripts/chapter2/janella_sequences.gd")
const DATA := "res://data/dialogue/chapter2/"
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
	var room := String(world.current_room.room_id)
	if room == "ConnectionPath" and not StoryManager.get_global("janella_route_started",false): StoryManager.set_global("janella_route_started",true)
	elif room == "QuietRelay" and not StoryManager.get_global("janella_met",false): request_encounter()
	elif room == "StillwaterCourt" and StoryManager.get_global("janella_boss_complete",false) and not StoryManager.get_global("janella_post_battle_seen",false):
		_running = true
		_post_battle.call_deferred()
func request_encounter() -> bool:
	if not _idle() or StoryManager.get_global("janella_boss_complete",false): return false
	var room := String(world.current_room.room_id)
	if room not in ["QuietRelay","StillwaterCourt"] or not StoryManager.get_global("janella_puzzle_3_complete",false): return false
	if room == "QuietRelay" and StoryManager.get_global("janella_met",false): return false
	if room == "StillwaterCourt" and not StoryManager.get_global("janella_met",false): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	if room == "QuietRelay": _introduction.call_deferred()
	else: _confront.call_deferred()
	return true
func _introduction() -> void:
	if await cinematic.run(SEQUENCES.introduction()):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _confront() -> void:
	if not await cinematic.run(SEQUENCES.confrontation(bool(StoryManager.get_global("janella_confrontation_seen",false)))):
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
	if await cinematic.run(SEQUENCES.after_battle(String(StoryManager.get_global("janella_boss_outcome","")))):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()
