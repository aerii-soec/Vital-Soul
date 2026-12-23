extends Node
## Host-only route orchestration. Existing campaign classification is never authored here.
## Neutral combat consumes the existing guarded entry hook; other routes keep their story-only outcomes.
signal neutral_battle_requested(definition: Resource)
const DEFINITION: Resource = preload("res://data/enemies/nim.tres")
const DATA := "res://data/dialogue/chapter5/nim/"
const TRUTH_FLAGS := {
	"nim_truth_revealed":true, "vital_origin_revealed":true,
	"protagonists_are_vital_revealed":true, "vital_split_truth_revealed":true,
	"vital_recombination_risk_revealed":true
}
var _running := false
var _watch: Timer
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
	if is_inside_tree():
		world.battle.controller.battle_finished.connect(_battle_finished)
		neutral_battle_requested.connect(_start_neutral)

func _battle_finished(id: int, outcome: String) -> void:
	if not _available() or not multiplayer.is_server() or _route() != "neutral": return
	var controller = world.battle.controller
	if controller.battle_id != id or controller.enemy == null or controller.enemy.enemy_id != &"nim": return
	cinematic.finish()
	if outcome not in ["peaceful","defeated"]: return
	if not StoryManager.get_global("nim_truth_revealed",false) or not StoryManager.get_global("nim_neutral_battle_unlocked",false): return
	if StoryManager.update_variables({"nim_boss_complete":true,"nim_boss_outcome":outcome,"nim_encounter_complete":true,"vital_route_unlocked":true}):
		SaveManager.request_autosave()

func _available() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and multiplayer != null and not NetworkManager.is_disconnecting and is_instance_valid(world) and is_instance_valid(world.current_room)

func _idle() -> bool:
	return _available() and multiplayer.is_server() and not _running and not cinematic.blocks_checkpoint() and not world.transitions.busy and not SaveManager.is_loading_campaign() and not world.battle.controller.is_active() and not DialogueManager.current_view().get("active",false) and not ChoiceManager.is_choice_active()

func _route() -> String:
	# Reuse the exact classifier that StoryManager uses for its authoritative value.
	return String(CampaignRoutes.classify(StoryManager.get_globals()).route)

func _eligible() -> bool:
	if world.current_room.room_id != &"NimChamber": return false
	if not StoryManager.get_global("nim_route_unlocked",false) or not StoryManager.get_global("jherome_boss_complete",false): return false
	var route := _route()
	if route not in ["pacifist","neutral","genocide"]: return false
	var saved := String(StoryManager.get_global("nim_route_variant",""))
	if not saved.is_empty() and saved != route: return false
	if route == "pacifist" and StoryManager.get_global("jherome_boss_outcome","") != "peaceful": return false
	return not StoryManager.get_global("nim_encounter_complete",false) and StoryManager.get_global("nim_boss_outcome","") != "killed"

func _reconcile() -> void:
	if not _idle() or world.get_node("ArrivalDirector").startup_pending: return
	if not world.offline_mode and not NetworkManager.simulation_started: return
	if not _eligible(): return
	if _route() == "neutral" and StoryManager.get_global("nim_neutral_battle_unlocked",false): return
	request_encounter()

func request_encounter() -> bool:
	if not _idle() or not _eligible(): return false
	if _route() == "neutral" and StoryManager.get_global("nim_neutral_battle_unlocked",false): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	_begin.call_deferred()
	return true

func _begin() -> void:
	if not _available() or not _eligible():
		if _available(): cinematic.abort()
		_running = false
		return
	var route := _route()
	var sequence: Array[Dictionary] = [
		{"kind":"quiet"}, {"kind":"party"},
		{"kind":"face","actor":"Objects/Nim","direction":Vector2.DOWN},
		{"kind":"flags","values":{"nim_met":true,"nim_route_variant":route}}
	]
	if route == "genocide":
		var file := "genocide_arrival.json" if StoryManager.get_global("jherome_boss_outcome","") == "killed" else "genocide_arrival_alive.json"
		sequence.append_array([
			{"kind":"dialogue","file":DATA + file},
			{"kind":"fade","out":true},
			# One atomic, persisted consequence; no battle controller call.
			{"kind":"flags","values":{"nim_encounter_complete":true,"nim_boss_complete":true,"nim_boss_outcome":"killed","vital_route_unlocked":true}},
			{"kind":"wait","seconds":0.35}, {"kind":"fade","out":false}
		])
	else:
		if not StoryManager.get_global("nim_truth_revealed",false):
			var intro := "intro_pacifist.json" if route == "pacifist" else "intro_neutral_dead.json" if StoryManager.get_global("jherome_boss_outcome","") == "killed" else "intro_neutral_alive.json"
			sequence.append_array([
				{"kind":"dialogue","file":DATA + intro},
				{"kind":"dialogue","file":DATA + "truth.json"},
				{"kind":"flags","values":TRUTH_FLAGS}
			])
		if route == "pacifist":
			sequence.append_array([
				{"kind":"dialogue","file":DATA + "pacifist_trust.json"},
				{"kind":"flags","values":{"nim_encounter_complete":true,"nim_boss_complete":true,"nim_boss_outcome":"peaceful","vital_route_unlocked":true}}
			])
		else:
			sequence.append_array([
				{"kind":"dialogue","file":DATA + "neutral_barrier.json"},
				{"kind":"flags","values":{"nim_neutral_battle_unlocked":true}}
			])
	if await cinematic.run(sequence):
		if _available():
			cinematic.finish()
			SaveManager.request_autosave()
			# Only a future designed Neutral battle may consume this entry point.
			if route == "neutral":
				_running = false
				request_neutral_battle()
	_running = false

func request_neutral_battle() -> bool:
	if not _idle() or not _eligible() or _route() != "neutral": return false
	if not StoryManager.get_global("nim_truth_revealed",false) or not StoryManager.get_global("nim_neutral_battle_unlocked",false): return false
	if neutral_battle_requested.get_connections().is_empty(): return false
	# Consumers run on the host only and must reserve their battle/cinematic guard
	# synchronously. Clients never send route, outcome, or a combat definition.
	neutral_battle_requested.emit(DEFINITION)
	return true

func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()


func _start_neutral(_definition: Resource) -> void:
	if not _idle() or not _eligible() or _route()!="neutral": return
	if not cinematic.reserve_checkpoint(): return
	_running=true
	_launch_neutral.call_deferred()
func _launch_neutral() -> void:
	if not _available() or not _eligible() or _route()!="neutral":
		if _available(): cinematic.abort()
		_running=false
		return
	var steps: Array[Dictionary]=[{"kind":"quiet"},{"kind":"party"},{"kind":"fade","out":true}]
	if await cinematic.run(steps):
		if not _available(): return
		world.battle.controller.enemy=DEFINITION as BattleEnemyDefinition
		if world.battle.controller.begin(): cinematic.finish(true)
		else: cinematic.abort()
	_running=false
