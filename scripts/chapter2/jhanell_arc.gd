extends Node
## Chapter 2 content only. Existing managers own battles, saves and network state.
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/jhanell.tres")
const SEQUENCES := preload("res://scripts/chapter2/jhanell_sequences.gd")
const DATA := "res://data/dialogue/chapter2/"
var _running := false
var _boss_id := -1
var _watch: Timer
var _completion_shown := false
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
	StoryManager.state_changed.connect(_completion)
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
	if room == "SanctuaryApproach" and not StoryManager.get_global("jhanell_approach_seen",false) and _idle():
		_history()
		_running = true
		_approach.call_deferred()
	elif room == "RootSanctuary":
		if StoryManager.get_global("jhanell_boss_complete",false):
			if not StoryManager.get_global("jhanell_post_battle_seen",false):
				_running = true
				_post_battle.call_deferred()
		elif not StoryManager.get_global("jhanell_met",false): request_encounter()
func _history() -> void:
	var losses := 0
	for key in ["leynard_boss_outcome","wilson_boss_outcome","rjay_boss_outcome","emman_boss_outcome","janella_boss_outcome"]:
		if StoryManager.get_global(key,"") == "killed": losses += 1
	StoryManager.update_variables({"jhanell_route_started":true,"jhanell_prior_losses":losses})
func _approach() -> void:
	if await cinematic.run(SEQUENCES.approach()):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func request_encounter() -> bool:
	if not _idle() or StoryManager.get_global("jhanell_boss_complete",false): return false
	var room := String(world.current_room.room_id)
	if room != "RootSanctuary" or not StoryManager.get_global("jhanell_puzzle_3_complete",false): return false
	_history()
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	if not StoryManager.get_global("jhanell_met",false): _introduction.call_deferred()
	else: _confront.call_deferred()
	return true
func _introduction() -> void:
	if await cinematic.run(SEQUENCES.introduction()):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _confront() -> void:
	if not await cinematic.run(SEQUENCES.confrontation(bool(StoryManager.get_global("jhanell_confrontation_seen",false)))):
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
	if await cinematic.run(SEQUENCES.after_battle(String(StoryManager.get_global("jhanell_boss_outcome","")))):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()

func _campaign_loaded() -> void:
	_boss_id = -1
	_completion_shown = false
	_reconcile.call_deferred()
func _completion(_revision: int) -> void:
	if not _available(): return
	if int(StoryManager.get_global("chapter",1)) > 2: return
	if not StoryManager.get_global("chapter_2_complete",false):
		_completion_shown = false
		return
	if not _completion_shown:
		_completion_shown = true
		$CompletionTitle.show_chapter("CHAPTER 2 COMPLETE")
