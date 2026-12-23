extends RefCounted
## Host-authored windows on the existing battle clock; never modifies InputMap/settings.
const WARNING := 0.8
static func route(globals: Dictionary) -> String:
	var result := CampaignRoutes.classify(globals)
	return String(result.route) if result.completed == 12 else "pending"
static func append_window(events: Array, at: float, seconds: float, peers: Array, swap: bool = true) -> void:
	events.append({"warning_at":maxf(0,at - WARNING),"at":at,"until":at + seconds,"peers":peers.duplicate(),"swap":swap})
static func configure(p: Dictionary, model: BattleModel, final: bool) -> void:
	if model.enemy_state.get("route_variant","") != "genocide": return
	p["genocide"] = true
	p["corruption_windows"] = []
	var peers: Array = []
	for member in model.members: peers.append(member.peer_id)
	var specs: Array = p.get("segments",[])
	if specs.is_empty(): specs = [{"pattern":p.get("pattern",""),"offset":0.0,"until":p.get("active_duration",12),"params":p}]
	for spec in specs:
		var q: Dictionary = spec.params
		q["genocide"] = true
		var pattern := String(spec.pattern)
		var offset := float(spec.offset)
		var duration := float(spec.until) - offset
		if pattern == "creator_trials":
			q["gravity_period"] = 1.9 if final else 2.5
			q["parry_interval"] = 0.18 if final else 0.20
			q["mirror_interval"] = 0.85 if final else 1.15
			q["mirror_speed"] = 320.0 if final else 220.0
			q["platform_interval"] = 0.60 if final else 0.80
			q["platform_speed"] = 560.0 if final else 440.0
			var round_at := offset
			for round in q.get("rounds",[]):
				for rank in range(mini(peers.size(),round.boxes.size())):
					var mode := int(round.boxes[rank])
					# Parry remains a clean directional/timing test, with its authored cadence.
					if mode == 1: continue
					var at := round_at + 0.5 + (4.2 if final else 2.0)
					var seconds := minf(3.0,float(round.seconds) - (4.2 if final else 2.0) - 0.3)
					if seconds >= 1.0: append_window(p.corruption_windows,at,seconds,[peers[rank]],mode != 4)
				round_at += float(round.seconds) + 0.5
		elif pattern == "creator_racetrack":
			append_window(p.corruption_windows,offset + 3.0,2.5,peers)
			if final: append_window(p.corruption_windows,offset + 10.0,2.5,peers)
		elif pattern == "authors_decree":
			var invert_at := duration - 4.5
			var rule_end := invert_at - WARNING
			q["decree_steps"] = [{"at":0.0,"name":"STILL"},{"at":rule_end / 3,"name":"MOVE"},{"at":rule_end * 2 / 3,"name":"REVERSE"},{"at":rule_end,"name":"INVERT"}]
			append_window(p.corruption_windows,offset + invert_at,4.5,peers)
		elif pattern == "the_final_sentence":
			# Denser letters/strokes, without a blanket speed multiplier or corrupt golden period.
			q["count"] = 32
			q["interval"] = 0.75
			q["sentence_strokes"] = true
			append_window(p.corruption_windows,offset + 4.0,3.0,peers)
			append_window(p.corruption_windows,offset + 16.0,3.0,peers)
		elif final or model.turn % 2 == 0:
			var at := 1.8 if pattern == "corrupted_paragraph" else 2.6 if pattern == "unfinished_manuscript" else 2.35
			append_window(p.corruption_windows,offset + at,3.0,peers)
static func state(p: Dictionary, elapsed: float, peer: int, alive: bool = true) -> Dictionary:
	var result := {"inverted":false,"swap":false,"warning":false,"label":"","genocide":bool(p.get("genocide",false))}
	if not alive or not result.genocide: return result
	for event in p.get("corruption_windows",[]):
		if peer not in event.peers: continue
		if elapsed >= float(event.warning_at) and elapsed < float(event.at):
			result.warning = true
			result.label = "INVERT INCOMING - UP/DOWN, LEFT/RIGHT"
		elif elapsed >= float(event.at) and elapsed < float(event.until):
			result.inverted = true
			result.swap = bool(event.swap)
			result.label = "CONTROL: INVERTED - UP/DOWN, LEFT/RIGHT"
		elif elapsed >= float(event.until) and elapsed < float(event.until) + 0.9:
			result.label = "CONTROL: NORMAL"
	return result
static func transform(raw: Vector2, state_value: Dictionary) -> Vector2:
	return -raw if state_value.get("inverted",false) else raw
