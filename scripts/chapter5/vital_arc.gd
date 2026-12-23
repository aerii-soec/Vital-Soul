extends Node
## Host orchestration only. Route classification, saves, votes and combat stay in
## their existing owners. A fixed campaign route is consumed, never written here.
const ENDINGS=preload("res://scripts/story/campaign_ending_resolver.gd")
const EPILOGUE=preload("res://scripts/story/epilogue_catalog.gd")
const DATA := "res://data/dialogue/chapter5/vital/"
const ENEMIES := {"pacifist":preload("res://data/enemies/vital_pacifist.tres"),"neutral":preload("res://data/enemies/vital_neutral.tres"),"genocide":preload("res://data/enemies/vital_genocide.tres")}
var _running := false
var _watch: Timer
@onready var world: Node=get_parent()
@onready var cinematic: CutsceneDirector=world.get_node("CutsceneDirector")
func _ready() -> void:
	_watch=Timer.new()
	_watch.wait_time=0.35
	add_child(_watch)
	_watch.timeout.connect(_reconcile)
	_watch.start()
	_bind.call_deferred()
func _bind() -> void:
	if is_inside_tree(): world.battle.controller.battle_finished.connect(_battle_finished)
func _available() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and multiplayer!=null and not NetworkManager.is_disconnecting and is_instance_valid(world) and is_instance_valid(world.current_room)
func _idle() -> bool:
	return _available() and multiplayer.is_server() and not _running and not cinematic.blocks_checkpoint() and not world.transitions.busy and not SaveManager.is_loading_campaign() and not world.battle.controller.is_active() and not DialogueManager.current_view().get("active",false) and not ChoiceManager.is_choice_active()
func _eligible() -> bool:
	if world.current_room.room_id!=&"PulseHeart" or StoryManager.get_global("game_complete",false): return false
	if not StoryManager.get_global("vital_route_unlocked",false) or not StoryManager.get_global("nim_encounter_complete",false): return false
	var route:=String(StoryManager.get_global("campaign_route","pending"))
	if not ENEMIES.has(route): return false
	var saved:=String(StoryManager.get_global("vital_route_variant",""))
	if not saved.is_empty() and saved!=route: return false
	if route=="pacifist" and (StoryManager.get_global("jherome_boss_outcome","")!="peaceful" or not StoryManager.get_global("nim_truth_revealed",false)): return false
	if route=="neutral" and (StoryManager.get_global("nim_boss_outcome","") not in ["peaceful","defeated"] or not StoryManager.get_global("nim_truth_revealed",false)): return false
	if route=="genocide" and StoryManager.get_global("nim_boss_outcome","")!="killed": return false
	return true
func _reconcile() -> void:
	if not _idle() or world.get_node("ArrivalDirector").startup_pending: return
	if not world.offline_mode and not NetworkManager.simulation_started: return
	if StoryManager.get_global("game_complete",false) and StoryManager.get_global("vital_ending_presented",false) and not StoryManager.get_global("campaign_completed",false):
		if ENDINGS.valid_saved(StoryManager.get_globals()): _checkpoint({"campaign_completed":true,"ending_checkpoint":"complete"})
		return
	if StoryManager.get_global("game_complete",false) and not StoryManager.get_global("vital_ending_presented",false):
		_running=true
		_present_ending.call_deferred()
		return
	if world.current_room.room_id!=&"PulseHeart": return
	if StoryManager.get_global("vital_met",false): return
	for actor in world.players.get_children():
		if actor.position.x>=280 and actor.position.y>215:
			request_encounter()
			return
func request_encounter() -> bool:
	if not _idle() or not _eligible(): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running=true
	_launch.call_deferred()
	return true
func _launch() -> void:
	if not _available() or not _eligible():
		if _available(): cinematic.abort()
		_running=false
		return
	var route:=String(StoryManager.get_global("campaign_route",""))
	var steps: Array[Dictionary]=[{"kind":"quiet"},{"kind":"party"}]
	if not StoryManager.get_global("vital_met",false): steps.append({"kind":"dialogue","file":DATA+"manifestation.json"})
	steps.append_array([{"kind":"flags","values":{"vital_met":true,"vital_route_variant":route}},{"kind":"dialogue","file":DATA+"intro_"+route+".json"},{"kind":"fade","out":true}])
	if await cinematic.run(steps):
		if not _available(): return
		world.battle.controller.enemy=ENEMIES[route]
		if world.battle.controller.begin(): cinematic.finish(true)
		else: cinematic.abort()
	_running=false
func _battle_finished(id: int, outcome: String) -> void:
	if not _available() or not multiplayer.is_server(): return
	var controller=world.battle.controller
	if id!=controller.battle_id or not BattleVital.is_enemy(controller.enemy): return
	cinematic.finish()
	if outcome not in ["peaceful","defeated","killed"]: return
	var route:=String(StoryManager.get_global("campaign_route",""))
	if route!=BattleVital.route(controller.model) or not controller.model.final_attack_completed: return
	if StoryManager.get_global("game_complete",false): return
	var ending: String=ENDINGS.resolve(StoryManager.get_globals(),outcome,controller.model.enemy_state,controller.model.final_attack_completed)
	if ending.is_empty(): return
	# The Pacifist final ACT/affirmations have already established all five lives
	# and coexistence=100. Neutral consent/death are finalized before this signal.
	if not StoryManager.update_variables({"vital_battle_complete":true,"vital_boss_outcome":outcome,"campaign_ending":ending,"true_ending_complete":ending=="vital_soul","great_pulse_final_state":ENDINGS.PULSE[ending],"chapter_5_complete":true,"game_complete":true,"campaign_completed":true,"campaign_completed_at":int(Time.get_unix_time_from_system()),"ending_checkpoint":"epilogue","ending_beat":0,"vital_ending_presented":false}): return
	controller.close_battle()
	_running=true
	_present_ending.call_deferred()
func _checkpoint(values: Dictionary) -> bool:
	if not _available() or not multiplayer.is_server(): return false
	cinematic.finish()
	if not StoryManager.update_variables(values): return false
	# A failed disk write leaves the ending locked in memory. The watcher retries
	# from the same committed cursor; no irreversible presentation runs unsaved.
	return SaveManager.save_campaign()
func _present_ending() -> void:
	if not _available(): return
	if not ENDINGS.valid_saved(StoryManager.get_globals()):
		push_error("Ending does not match the authoritative campaign route.")
		_running=false
		return
	var ending:=String(StoryManager.get_global("campaign_ending",""))
	if StoryManager.get_global("vital_ending_presented",false):
		_checkpoint({"campaign_completed":true,"ending_checkpoint":"complete"})
		_running=false
		return
	if String(StoryManager.get_global("ending_checkpoint","")) in ["credits","complete"]:
		_running=false
		return
	if not _checkpoint({"campaign_completed":true,"ending_checkpoint":"epilogue"}):
		_running=false
		return
	AudioManager.present_ending_audio(ending)
	var beats: Array[Dictionary]=EPILOGUE.beats(ending)
	var opening: Dictionary={"id":"opening","location":"res://scenes/world/chapter5/pulse_heart.tscn","signatures":ending,"seconds":3.0,"dialogue":"res://data/dialogue/endings/opening_"+ending+".json","dim":0.6 if ending=="dead_pulse" else 0.1}
	beats.push_front(opening)
	var index:=int(StoryManager.get_global("ending_beat",0))
	while index<beats.size():
		if not _available(): return
		var beat: Dictionary=beats[index]
		if not cinematic.reserve_checkpoint(): break
		var steps: Array[Dictionary]=[{"kind":"quiet"},{"kind":"fade","out":true},{"kind":"epilogue","beat":beat},{"kind":"fade","out":false},{"kind":"wait","seconds":float(beat.get("seconds",2.0))}]
		if beat.has("dialogue"): steps.append({"kind":"dialogue","file":beat.dialogue})
		steps.append({"kind":"fade","out":true})
		if not await cinematic.run(steps): break
		index+=1
		if not _checkpoint({"ending_beat":index}): break
	if _available() and index>=beats.size():
		_checkpoint({"ending_checkpoint":"credits"})
	_running=false
func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()
