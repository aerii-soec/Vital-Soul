extends RefCounted
## Pure deterministic roll/effect rules, called only from host-owned battle flow.
const CONFIG=preload("res://data/battle/gamble/default.tres")
const EFFECT_IDS := ["heal","full_heal","guard","fight_up","fight_down","mobility","hurt","halve_hp","slow","fragile","weak_guard","cleanse","lucky","unlucky"]
const IDS := ["HEART","SHIELD","BLADE","SPARK","STAR","SKULL"]
static func validation_errors() -> PackedStringArray:
	var errors:=PackedStringArray()
	var total:=0
	for id in IDS:
		var weight: Variant=CONFIG.weights.get(id,0)
		if not weight is int or int(weight)<=0: errors.append("Invalid weight: "+id)
		else: total+=int(weight)
		if not CONFIG.symbols.has(id): errors.append("Missing symbol: "+id); continue
		for field in ["base","pair","triple"]:
			if not CONFIG.symbols[id].get(field) is Array: errors.append("Missing "+id+" "+field); continue
			for effect in CONFIG.symbols[id][field]:
				if not effect is Dictionary or String(effect.get("id","")) not in EFFECT_IDS:
					errors.append("Unknown effect for "+id)
					continue
				if effect.id in ["heal","guard","fight_up","fight_down","mobility","hurt","slow","lucky","unlucky"]:
					if not effect.get("value") is int and not effect.get("value") is float: errors.append("Missing numeric effect value: "+id)
					elif float(effect.value)<=0: errors.append("Nonpositive effect: "+id)
				if effect.id=="guard" and (float(effect.get("fraction",0))<=0 or float(effect.get("fraction",0))>=1): errors.append("Invalid guard damage fraction")
				if effect.id=="mobility" and (float(effect.get("resistance",-1))<0 or float(effect.get("resistance",0))>CONFIG.max_force_resistance): errors.append("Invalid movement resistance")
		if CONFIG.symbols[id].get("triple_name","").is_empty(): errors.append("Missing triple name: "+id)
		if CONFIG.icons.has(id) and not CONFIG.icons[id] is Texture2D: errors.append("Invalid optional icon: "+id)
	if total<=0 or CONFIG.weights.size()!=6: errors.append("Invalid six-symbol odds")
	for pool in [CONFIG.lucky_options,CONFIG.lucky_pair_options,CONFIG.unlucky_options]:
		if pool.size()<3: errors.append("Missing luck-effect options")
		for effect in pool:
			if not effect is Dictionary or String(effect.get("id","")) not in EFFECT_IDS: errors.append("Unknown luck-effect ID")
	for pool in [CONFIG.lucky_options,CONFIG.lucky_pair_options]:
		var ids: Array=[]
		for effect in pool:
			if not effect is Dictionary: continue
			var id:=String(effect.get("id",""))
			if id not in ["heal","guard","fight_up","mobility","cleanse"] or id in ids: errors.append("Invalid/duplicate positive luck option")
			ids.append(id)
		for required in ["guard","fight_up","mobility"]:
			if required not in ids: errors.append("Missing guaranteed useful luck option: "+required)
	var negative_ids: Array=[]
	for effect in CONFIG.unlucky_options:
		if not effect is Dictionary: continue
		var id:=String(effect.get("id",""))
		if id not in ["hurt","slow","fight_down","fragile","weak_guard"] or id in negative_ids: errors.append("Invalid/duplicate negative luck option")
		negative_ids.append(id)
	if "hurt" not in negative_ids: errors.append("Missing valid negative fallback")
	if CONFIG.symbols.size()!=6: errors.append("Exactly six symbol definitions required")
	for id in CONFIG.icons:
		if id not in IDS: errors.append("Icon has unknown symbol ID")
	if CONFIG.spin_seconds<0.8 or CONFIG.spin_seconds>2.0: errors.append("Spin duration outside quick presentation range")
	if CONFIG.max_guard_charges<1 or CONFIG.max_guard_charges>4: errors.append("Guard charge cap outside 1-4")
	if CONFIG.max_fight_bonus<1 or CONFIG.max_fight_bonus>8 or CONFIG.max_fight_penalty<1 or CONFIG.max_fight_penalty>2: errors.append("Invalid next-FIGHT caps")
	if CONFIG.max_speed_bonus<0 or CONFIG.max_speed_bonus>0.25 or CONFIG.max_slow<0 or CONFIG.max_slow>0.22 or CONFIG.max_force_resistance<0 or CONFIG.max_force_resistance>0.3: errors.append("Invalid dodge mobility caps")
	return errors
static func seed_for(battle: int, turn: int, slot: int) -> int:
	return battle*1000003+turn*7919+slot*104729+260003
static func roll(seed_value: int, member: BattleParticipant) -> Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	var total:=0
	for id in IDS: total+=int(CONFIG.weights[id])
	var reels: Array[String]=[]
	for reel in range(3):
		var pick:=rng.randi_range(1,total)
		for id in IDS:
			pick-=int(CONFIG.weights[id])
			if pick<=0: reels.append(id); break
	var counts: Dictionary={}
	for id in reels: counts[id]=int(counts.get(id,0))+1
	var result: Dictionary={"symbols":reels,"outcome":"MIXED FORTUNE","effects":[],"pairs":[],"triple":false,"resolved":false}
	for id in IDS:
		var count:=int(counts.get(id,0))
		if count==0: continue
		var definition: Dictionary=CONFIG.symbols[id]
		if count==3:
			result.outcome=definition.triple_name
			result.triple=true
		elif count==2:
			result.pairs.append(id)
			result.outcome=String(definition.get("pair_name",id+" PAIR"))
		var effects: Array=definition["triple" if count==3 else "pair" if count==2 else "base"]
		for original in effects:
			var effect: Dictionary=original.duplicate(true)
			effect["symbol"]=id
			if effect.id=="lucky":
				var useful: Array=[]
				var options: Array=CONFIG.lucky_pair_options if int(effect.value)==2 else CONFIG.lucky_options
				for option in options:
					if option.id=="heal" and member.health+(5 if counts.has("HEART") else 0)>=member.max_health: continue
					if option.id=="cleanse" and not (member.gamble_status.fragile or member.gamble_status.slow>0 or member.gamble_status.fight_penalty>0 or member.gamble_status.weak_guard): continue
					useful.append(option.duplicate(true))
				for j in range(int(effect.value)):
					var candidates: Array=[]
					for option in useful:
						if option.id=="guard" and counts.has("SHIELD") and int(option.value)<=1: continue
						if option.id=="fight_up" and (counts.has("BLADE") or member.gamble_status.fight_bonus>=int(option.value)): continue
						if option.id=="mobility" and counts.has("SPARK") and float(option.value)<=0.08: continue
						candidates.append(option)
					var pool: Array=candidates if not candidates.is_empty() else useful
					var chosen: Dictionary=pool[rng.randi_range(0,pool.size()-1)]
					var index:=useful.find(chosen)
					var selected: Dictionary=useful.pop_at(index)
					selected["symbol"]="STAR"
					result.effects.append(selected)
			elif effect.id=="unlucky":
				var negatives: Array=[]
				for option in CONFIG.unlucky_options:
					if option.id=="weak_guard" and not counts.has("SHIELD") and member.gamble_status.guard_charges<=0: continue
					negatives.append(option)
				var selected: Dictionary=negatives[rng.randi_range(0,negatives.size()-1)].duplicate()
				selected["symbol"]="SKULL"
				result.effects.append(selected)
			else: result.effects.append(effect)
	for effect in result.effects: effect["text"]=describe(effect)
	return result
static func describe(effect: Dictionary) -> String:
	match String(effect.id):
		"heal": return "+%d HP" % int(effect.value)
		"full_heal": return "Full recovery (current HP cap applies)"
		"guard": return "+%d protection charge(s)" % int(effect.value)
		"fight_up": return "Next successful FIGHT +%d" % int(effect.value)
		"mobility": return "Next dodge: speed +%d%% / force resistance %d%%" % [roundi(float(effect.value)*100),roundi(float(effect.resistance)*100)]
		"hurt": return "Bad luck: -%d HP (minimum 1)" % int(effect.value)
		"halve_hp": return "BUST: current HP halved (minimum 1)"
		"slow": return "Next dodge: speed -%d%%" % roundi(float(effect.value)*100)
		"fight_down": return "Next FIGHT -%d" % int(effect.value)
		"fragile": return "Next dodge: Fragile (+1 incoming damage)"
		"weak_guard": return "Next dodge: weakened protection"
		"cleanse": return "Cleanse one minor Gamble debuff"
	return ""
static func apply(model: BattleModel, member: BattleParticipant) -> void:
	if member.health<=0 or member.gamble.get("resolved",false): return
	var status=member.gamble_status
	for effect in member.gamble.get("effects",[]):
		match String(effect.id):
			"heal": model.heal(member,int(effect.value))
			"full_heal": model.heal(member,member.max_health)
			"hurt": member.health=maxi(1,member.health-int(effect.value))
			"halve_hp": member.health=maxi(1,floori(member.health*0.5))
			"guard":
				status.guard_charges=mini(CONFIG.max_guard_charges,maxi(status.guard_charges,int(effect.value)))
				status.guard_fraction=minf(status.guard_fraction,float(effect.get("fraction",0.5)))
			"fight_up": status.fight_bonus=mini(CONFIG.max_fight_bonus,maxi(status.fight_bonus,int(effect.value)))
			"fight_down": status.fight_penalty=mini(CONFIG.max_fight_penalty,maxi(status.fight_penalty,int(effect.value)))
			"mobility":
				status.speed_bonus=minf(CONFIG.max_speed_bonus,maxf(status.speed_bonus,float(effect.value)))
				status.force_resistance=minf(CONFIG.max_force_resistance,maxf(status.force_resistance,float(effect.resistance)))
			"slow": status.slow=minf(CONFIG.max_slow,maxf(status.slow,float(effect.value)))
			"fragile": status.fragile=true
			"weak_guard": status.weak_guard=true
			"cleanse":
				if status.fragile: status.fragile=false
				elif status.slow>0: status.slow=0
				elif status.fight_penalty>0: status.fight_penalty=0
				else: status.weak_guard=false
	member.gamble["resolved"]=true
	model.log.append("%s: %s | %s" % [member.display_name," / ".join(member.gamble.symbols),member.gamble.outcome])
	for effect in member.gamble.get("effects",[]): model.log.append(String(effect.text))
