class_name AudienceAttention
extends RefCounted
## Battle-local host state. Campaign saves never contain this mechanic.
const PATTERNS := ["feather_fan", "spotlight_sweep", "charm_parade", "center_stage", "eyes_on_me"]
var cooldowns: Dictionary = {}
var _committed: Dictionary = {}
var owners: Array[int] = []
var look_away := false
var _look_away_at := -1.0

static func enabled(packet: Dictionary) -> bool:
	return String(packet.get("pattern_id","")) in PATTERNS or bool(packet.get("params",{}).get("audience_theme",false))
static func tier(value: float) -> int:
	return 0 if value < 34 else 1 if value < 67 else 2
static func current_segment(packet: Dictionary, elapsed: float) -> Dictionary:
	var params: Dictionary = packet.get("params",{})
	if String(packet.get("pattern_id","")) != "boss_final_sequence": return {"offset":0.0,"until":packet.get("duration",14.0),"params":params,"pattern":packet.get("pattern_id","")}
	for segment in params.get("segments",[]):
		if elapsed >= float(segment.offset) and elapsed < float(segment.until): return segment
	return {}
static func spotlights_at(packet: Dictionary, elapsed: float) -> Array[Vector2]:
	var segment := current_segment(packet,elapsed)
	var result: Array[Vector2] = []
	if segment.is_empty(): return result
	var age := elapsed - float(segment.offset)
	if age < 0.85: return result # Opening telegraph before contesting.
	var params: Dictionary = segment.params
	if bool(params.get("curtain_call",false)): return result
	var phase := posmod(int(params.get("route_seed",0)) + floori(age / (3.6 - int(params.get("attention_tier",0)) * 0.5)),3)
	result.append(Vector2(64 + phase * 80,84))
	if String(segment.pattern) == "center_stage": result[0] = Vector2(144,76)
	if int(params.get("party_size",1)) >= 3: result.append(Vector2(224 - phase * 80,30))
	return result
func begin_attack(model: BattleModel) -> void:
	cooldowns.clear()
	_committed.clear()
	owners.clear()
	look_away = false
	_look_away_at = -1
	model.enemy_state["attention"] = clampf(float(model.enemy_state.get("attention",35)),0,100)
func prepare(params: Dictionary, model: BattleModel, seed_value: int) -> Dictionary:
	params["audience_theme"] = true
	params["attention_marks"] = []
	params["route_seed"] = seed_value
	params["party_size"] = model.members.size()
	params["attention_tier"] = tier(float(model.enemy_state.get("attention",35)))
	params["starting_attention"] = float(model.enemy_state.get("attention",35))
	for segment in params.get("segments",[]):
		segment.params["route_seed"] = seed_value
		segment.params["party_size"] = model.members.size()
		segment.params["attention_tier"] = params.attention_tier
	return params
func tick(delta: float, elapsed: float, packet: Dictionary, model: BattleModel) -> bool:
	for peer in cooldowns: cooldowns[peer] = maxf(0,float(cooldowns[peer]) - delta)
	owners.clear()
	var lights := spotlights_at(packet,elapsed)
	for light in lights:
		var owner := 0
		for member in model.members:
			if member.health > 0 and member.position.distance_squared_to(light) <= 20 * 20:
				owner = member.peer_id
				break
		owners.append(owner)
	var segment := current_segment(packet,elapsed)
	if segment.is_empty(): return false
	var curtain := bool(segment.params.get("curtain_call",false))
	var value := float(model.enemy_state.get("attention",35))
	var watching := owners.count(0) == owners.size()
	value += delta * (-18.0 if curtain else 2.0 if watching else -3.0)
	model.enemy_state["attention"] = clampf(value,0,100)
	var changed := false
	# Freeze complexity when each clip starts. Earlier hazards stay intact.
	for index in range(packet.params.get("segments",[]).size()):
		var spec: Dictionary = packet.params.segments[index]
		if elapsed < float(spec.offset) or _committed.has(index): continue
		_committed[index] = true
		spec.params["attention_tier"] = tier(float(model.enemy_state.attention))
		changed = true
	if bool(segment.params.get("last_chance",false)) and value < 34 and not look_away:
		look_away = true
		_look_away_at = elapsed
	return changed
func steal(peer: int, elapsed: float, packet: Dictionary, model: BattleModel) -> bool:
	var member := model.member_for_peer(peer)
	if member == null or member.health <= 0 or float(cooldowns.get(peer,0)) > 0: return false
	var near := false
	for light in spotlights_at(packet,elapsed):
		if member.position.distance_squared_to(light) <= 24 * 24: near = true; break
	if not near: return false
	cooldowns[peer] = 3.0
	model.enemy_state["attention"] = clampf(float(model.enemy_state.get("attention",35)) - 18,0,100)
	var marks: Array = packet.params.get("attention_marks",[])
	# Keep only current retakes; no unbounded history or per-frame RPCs.
	for index in range(marks.size() - 1,-1,-1):
		if elapsed - float(marks[index].at) > 1.7: marks.remove_at(index)
	if marks.size() < 8: marks.append({"at":elapsed,"position":member.position,"peer_id":peer})
	packet.params["attention_marks"] = marks
	var segment := current_segment(packet,elapsed)
	if bool(segment.get("params",{}).get("last_chance",false)) and float(model.enemy_state.attention) < 34 and not look_away:
		look_away = true
		_look_away_at = elapsed
	return true
func snapshot(model: BattleModel, packet: Dictionary, elapsed: float) -> Dictionary:
	if not enabled(packet): return {}
	var segment := current_segment(packet,elapsed)
	var curtain := bool(segment.get("params",{}).get("curtain_call",false))
	return {"attention":roundi(float(model.enemy_state.get("attention",35))),"tier":tier(float(model.enemy_state.get("attention",35))),"owners":owners.duplicate(),"look_away":look_away,"away_groups":clampi(1 + floori((elapsed - _look_away_at) / 0.65),1,3) if look_away else 0,"curtain_call":curtain,"curtain_progress":clampf((elapsed - float(segment.get("offset",0))) / 3.0,0,1) if curtain else 0.0}
