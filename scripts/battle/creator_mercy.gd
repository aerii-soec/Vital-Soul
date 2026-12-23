extends RefCounted
## Pacifist orchestration only; ACT definitions and attack tuning remain editable resources.
static func enabled(model: BattleModel) -> bool:
	return model.enemy_state.get("route_variant","") == "pacifist"
static func claim_act(model: BattleModel, act: BattleActDefinition) -> bool:
	if not model.is_act_available(act) or int(model.enemy_state.get("peace_act_turn",-1)) == model.turn: return false
	for member in model.members:
		if member.health > 0 and member.command == BattleModel.Command.FIGHT:
			model.log.append("Jherome waits. Give me one answer, not a word and a blow.")
			model.enemy_state["peace_act_turn"] = model.turn
			return false
	model.enemy_state["peace_act_turn"] = model.turn
	return true
static func after_actions(model: BattleModel) -> void:
	var attacked := false
	for member in model.members:
		if member.health > 0 and member.command == BattleModel.Command.FIGHT: attacked = true
	if attacked:
		model.enemy_state["fight_turns"] = int(model.enemy_state.get("fight_turns",0)) + 1
		model.log.append("So you still wished to know whether you could. ACT remains your answer.")
	if int(model.enemy_state.get("peace_step",0)) == 6 and not model.final_attack_triggered:
		model.final_attack_pending = true
static func complete_final(model: BattleModel) -> void:
	model.final_attack_completed = true
	model.enemy_state["final_survived"] = true
	model.enemy_state["peace_step"] = 7
	model.enemy_state["peace_stage"] = "FINAL_ACT"
	model.log = ["The book closes. No more attacks. ACT: WE'RE STILL HERE, then choose MERCY."]
static func rounds(count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var plans: Array = [[1],[2],[3],[4]] if count == 1 else [[1,2],[3,4]] if count == 2 else [[1,2,3],[4,4,4]] if count == 3 else [[1,2,3,4]]
	for boxes in plans: result.append({"seconds":4.5 if count == 1 else 6.0,"boxes":boxes,"shared_seed":count == 3})
	return result
static func sequence(enemy: BattleEnemyDefinition, count: int) -> BossFinalSequence:
	var result := enemy.final_sequence.duplicate(true) as BossFinalSequence
	var seconds := 0.0
	for round in rounds(count): seconds += float(round.seconds) + 0.5
	var trial: Dictionary = result.find_clip("trials")
	trial["seconds"] = seconds
	return result
static func parameters(base: Dictionary, model: BattleModel) -> Dictionary:
	var p := base.duplicate(true)
	if model.enemy_state.get("gentle_next",false):
		p["speed"] = float(p.get("speed",150)) * 0.85
		p["interval"] = float(p.get("interval",1.9)) * 1.15
		model.enemy_state["gentle_next"] = false
	if int(model.enemy_state.get("fight_turns",0)) >= 3:
		p["speed"] = float(p.get("speed",150)) * 1.25
		p["interval"] = float(p.get("interval",1.9)) * 0.85
	return p
static func personal_parameters(p: Dictionary, count: int) -> void:
	p["rounds"] = rounds(count)
	p["hard"] = false
	p["mercy"] = true
	p["parry_interval"] = 0.95
	p["parry_window"] = 0.40
	p["parry_warning"] = 0.9
	p["parry_speed"] = 80.0
	p["mirror_interval"] = 2.0
	p["mirror_speed"] = 120.0
	p["platform_interval"] = 1.8
	p["platform_speed"] = 220.0
	p["gravity_period"] = 3.5
static func cue(pattern: String, time: float, p: Dictionary) -> String:
	if not p.get("mercy",false): return ""
	if pattern == "inkstroke_barrage" and time >= 1.1 and time < 2.3: return "He redraws the stroke. An opening remains."
	if pattern == "unfinished_manuscript" and time >= 2.5 and time < 4.2: return "The book closes before its burst."
	if pattern == "corrupted_paragraph" and time >= 2.5 and time < 4.6: return "The next paragraph waits."
	if pattern == "redacted_reality" and time >= 2.0 and time < 3.6: return "He returns the missing margin."
	if pattern == "the_final_sentence" and time >= 11.5 and time < 13.0: return "The last mark slows. Its opening widens."
	return ""
