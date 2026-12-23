extends Node
## Route-gated orchestration reusing the same Creator encounter.
const BOSS: BattleEnemyDefinition = preload("res://data/enemies/jherome.tres")
const PACIFIST: BattleEnemyDefinition = preload("res://data/enemies/jherome_pacifist.tres")
const DATA := "res://data/dialogue/chapter5/jherome/"
var _running := false
var _boss_id := -1
var _watch: Timer
var _title_until := 0
var _title_epoch := -1
@onready var world: Node = get_parent()
@onready var cinematic: CutsceneDirector = world.get_node("CutsceneDirector")
func _ready() -> void:
	_watch = Timer.new()
	_watch.wait_time = 0.35
	add_child(_watch)
	_watch.timeout.connect(_reconcile)
	_bind.call_deferred()
func _bind() -> void:
	if not is_inside_tree(): return
	world.battle.controller.battle_finished.connect(_battle_finished)
	NetworkManager.peer_world_ready.connect(_peer_ready)
	SaveManager.campaign_loaded.connect(_loaded)
	_watch.start()
func _available() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and multiplayer != null and not NetworkManager.is_disconnecting and is_instance_valid(world) and is_instance_valid(world.current_room)
func _idle() -> bool:
	return _available() and multiplayer.is_server() and not _running and not cinematic.blocks_checkpoint() and not world.transitions.busy and not SaveManager.is_loading_campaign() and not world.battle.controller.is_active() and not DialogueManager.current_view().get("active",false) and not ChoiceManager.is_choice_active()
func _reconcile() -> void:
	if not _idle() or world.get_node("ArrivalDirector").startup_pending: return
	if not world.offline_mode and not NetworkManager.simulation_started: return
	var room := String(world.current_room.room_id)
	if room == "AncientApproach" and not StoryManager.get_global("chapter_5_title_seen",false):
		_running = true
		_open.call_deferred()
	elif room == "JheromeChamber" and StoryManager.get_global("jherome_boss_complete",false) and not StoryManager.get_global("jherome_records_seen",false):
		_running = true
		_records.call_deferred()
func _open() -> void:
	var sequence: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,155)},{"kind":"wait","seconds":1.6},{"kind":"dialogue","file":DATA + "approach.json"},{"kind":"flags","values":{"chapter":5,"chapter_5_started":true,"chapter_5_title_seen":true}}]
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
func request_encounter() -> bool:
	if not _idle() or world.current_room.room_id != &"JheromeChamber" or BattleJherome.CORRUPTION.route(StoryManager.snapshot().get("global",{})) not in ["neutral","genocide","pacifist"] or StoryManager.get_global("jherome_boss_complete",false): return false
	if SaveManager.can_save_campaign(): SaveManager.save_campaign()
	if not cinematic.reserve_checkpoint(): return false
	_running = true
	_begin.call_deferred()
	return true
func _begin() -> void:
	var variant := BattleJherome.CORRUPTION.route(StoryManager.snapshot().get("global",{}))
	if variant not in ["neutral","genocide","pacifist"]:
		cinematic.abort()
		_running = false
		return
	var sequence: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"flags","values":{"jherome_route_started":true,"jherome_route_variant":variant}},{"kind":"fade","out":true}]
	if not await cinematic.run(sequence): _running = false; return
	if not _available(): return
	world.battle.controller.enemy = PACIFIST if variant == "pacifist" else BOSS
	if world.battle.controller.begin():
		_boss_id = world.battle.controller.battle_id
		cinematic.finish(true)
	else: cinematic.abort()
	_running = false
func _battle_finished(id: int, _outcome: String) -> void:
	if not _available() or not multiplayer.is_server() or id != _boss_id: return
	_boss_id = -1
	cinematic.finish()
func _records() -> void:
	var file := "peaceful_records.json" if StoryManager.get_global("jherome_boss_outcome","") == "peaceful" else "records.json"
	var sequence: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"dialogue","file":DATA + file},{"kind":"flags","values":{"jherome_records_seen":true,"nim_route_unlocked":true}}]
	if await cinematic.run(sequence):
		cinematic.finish()
		SaveManager.request_autosave()
	_running = false
func _peer_ready(peer: int) -> void:
	if peer != 1 and _available() and multiplayer.is_server() and Time.get_ticks_msec() < _title_until and world.room_epoch == _title_epoch: _title.rpc_id(peer,_title_epoch)
@rpc("authority","call_remote","reliable")
func _title(epoch: int) -> void:
	if _available() and world.room_epoch == epoch: $Title.show_chapter("CHAPTER 5")
func _loaded() -> void:
	_boss_id = -1
	_running = false
	_title_until = 0
func _exit_tree() -> void:
	if is_instance_valid(_watch): _watch.stop()
