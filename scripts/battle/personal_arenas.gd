class_name BattlePersonalArenas
extends RefCounted
## Lightweight personal modes inside one encounter; no physics worlds or player copies.
const SIZE := Vector2(288,112)
const LANES := [24.0,56.0,88.0]
const MIRROR_OUTER := [10,24,38,74,88,102]
const MIRROR_INNER := [56]
const DIRECTIONS := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const NAMES := ["","PERFECT PARRY","DIVIDED SELF","THREE PLATFORMS","SHIFTING GRAVITY"]
var states: Dictionary = {}
var _pools: Dictionary = {}
var _active: Array[Dictionary] = []
var _cursor := 0
var _pool: Array = []
static func gravity_period(hard: bool) -> float:
	return 2.1 if hard else 2.5
func clear() -> void:
	states.clear()
	_pools.clear()
func remove_peer(peer: int) -> void:
	states.erase(peer)
	_pools.erase(peer)
func configure(roster: Array) -> void:
	clear()
	for record in roster:
		var peer := int(record.peer_id)
		states[peer] = {"peer_id":peer,"rank":int(record.rank),"slot":int(record.slot),"mode":0,"round":-1,"position":Vector2(100,56),"body":Vector2(188,56),"facing":Vector2.LEFT,"lane":1,"axis":0,"velocity":Vector2.ZERO,"gravity":Vector2.DOWN,"gravity_cycle":-1,"jump_held":false,"parried":[],"time":0.0,"safe":true,"hard":false,"seed":0}
		var pool: Array[Dictionary] = []
		for _index in range(48): pool.append({"shape":"circle","center":Vector2.ZERO,"radius":4.0,"size":Vector2.ZERO,"damaging":false,"kind":"","for_peer":peer,"index":-1})
		_pools[peer] = pool
static func round_at(p: Dictionary, time: float, rank: int) -> Dictionary:
	var offset := 0.0
	for index in range(p.get("rounds",[]).size()):
		var round: Dictionary = p.rounds[index]
		var seconds := float(round.seconds)
		if time < offset + 0.5 + seconds:
			var assignments: Array = round.boxes
			return {"index":index,"mode":int(assignments[clampi(rank,0,assignments.size() - 1)]),"time":time - offset - 0.5,"safe":time < offset + 0.5,"shared_seed":bool(round.get("shared_seed",false))}
		offset += seconds + 0.5
	return {"index":-1,"mode":0,"time":0.0,"safe":true}
func move(member: BattleParticipant, intent: Vector2, delta: float, p: Dictionary, time: float, seed_value: int, speed: float) -> void:
	speed *= member.gamble_status.move_multiplier()
	if not states.has(member.peer_id): return
	var s: Dictionary = states[member.peer_id]
	var round := round_at(p,time,int(s.rank))
	if int(s.round) != int(round.index):
		s.position = Vector2(100,56) if int(round.mode) == 2 else Vector2(144,56)
		s.lane = 1
		s.velocity = Vector2.ZERO
		s.gravity_cycle = -1
		s.parried.clear()
		s.axis = 0
		s.jump_held = true # Require release after a safe mode change.
		s.round = round.index
	s["health"] = member.health
	s.mode = round.mode
	s.time = maxf(0,float(round.time))
	s.safe = round.safe
	s.hard = bool(p.get("hard",false))
	s["mercy"] = bool(p.get("mercy",false))
	s["gravity_period"] = maxf(1.8,float(p.get("gravity_period",gravity_period(bool(s.hard)))))
	for key in ["parry_interval","parry_window","parry_warning","parry_speed","mirror_interval","mirror_speed","platform_interval","platform_speed"]:
		if p.has(key): s[key] = p[key]
		else: s.erase(key)
	s.seed = seed_value + (0 if round.get("shared_seed",false) else int(s.rank) * 197) + maxi(0,int(round.index)) * 71
	if s.safe or member.health <= 0:
		member.position = s.position
		return
	match int(s.mode):
		1:
			s.position = SIZE * 0.5
			if intent.length() > 0.4: s.facing = Vector2(signf(intent.x),0) if absf(intent.x) > absf(intent.y) else Vector2(0,signf(intent.y))
		2:
			s.position = (Vector2(s.position) + intent.limit_length(1) * speed * delta).clamp(Vector2(12,12),SIZE - Vector2(12,12))
		3:
			var axis := -1 if intent.y < -0.4 else 1 if intent.y > 0.4 else 0
			if axis != 0 and int(s.axis) != axis: s.lane = clampi(int(s.lane) + axis,0,2)
			s.axis = axis
			s.position = Vector2(144,LANES[int(s.lane)])
		4:
			var period := float(s.get("gravity_period",gravity_period(bool(s.hard))))
			var cycle := floori(float(s.time) / period)
			var gravity: Vector2 = DIRECTIONS[posmod(int(s.seed) + cycle,4)]
			if cycle != int(s.gravity_cycle):
				s.gravity = gravity
				s.gravity_cycle = cycle
				# Resolve the fall immediately, preserving the perpendicular position.
				var landing: Vector2 = s.position
				if not s.get("mercy",false):
					if gravity.x != 0: landing.x = SIZE.x - 6.0 if gravity.x > 0 else 6.0
					else: landing.y = SIZE.y - 6.0 if gravity.y > 0 else 6.0
				s.position = landing
				s.velocity = Vector2.ZERO
				s.jump_held = intent.dot(-gravity) > 0.55
			var jumping := intent.dot(-gravity) > 0.55
			var floor_point := SIZE * 0.5 + gravity * (SIZE * 0.5 - Vector2.ONE * BattleModel.SOUL_RADIUS)
			var grounded := absf((Vector2(s.position) - floor_point).dot(gravity)) <= 0.05 and Vector2(s.velocity).dot(gravity) >= 0
			# A fresh press launches only from the active gravity-facing floor.
			# Midair presses are consumed, never buffered into an automatic landing jump.
			if jumping and not s.jump_held and grounded: s.velocity = -gravity * 180.0
			s.jump_held = jumping
			s.velocity = (Vector2(s.velocity) + gravity * 360.0 * delta).limit_length(180)
			var next: Vector2 = Vector2(s.position) + Vector2(s.velocity) * delta
			s.position = next.clamp(Vector2(6,6),SIZE - Vector2(6,6))
			if not next.is_equal_approx(s.position): s.velocity = Vector2.ZERO
	s.body = SIZE - Vector2(s.position)
	member.position = s.position
func action(peer: int, parry_window: float = 0.28) -> bool:
	if not states.has(peer): return false
	var s: Dictionary = states[peer]
	if s.safe or int(s.mode) != 1: return false
	parry_window = float(s.get("parry_window",parry_window))
	var interval := maxf(0.18,float(s.get("parry_interval",0.20)))
	var index := roundi((float(s.time) - 1.0) / interval)
	if index < 0 or index in s.parried or absf(float(s.time) - (1 + index * interval)) > parry_window * 0.5: return false
	var direction: Vector2 = DIRECTIONS[posmod(index + int(s.seed),4)]
	if Vector2(s.facing).dot(direction) < 0.9: return false
	s.parried.append(index)
	return true
func _emit(shape: String, center: Vector2, radius: float, size: Vector2, damaging: bool, kind: String, index: int) -> void:
	if _cursor >= _pool.size(): return
	var h: Dictionary = _pool[_cursor]
	_cursor += 1
	h.shape = shape
	h.center = center
	h.radius = radius
	h.size = size
	h.damaging = damaging
	h.kind = kind
	h.index = index
	_active.append(h)
func hazards(peer: int) -> Array[Dictionary]:
	_active.clear()
	_cursor = 0
	if not states.has(peer): return _active
	var s: Dictionary = states[peer]
	if s.safe or int(s.mode) == 0 or int(s.get("health",1)) <= 0: return _active
	_pool = _pools[peer]
	var time := float(s.time)
	var hard := bool(s.hard)
	match int(s.mode):
		1:
			var interval := maxf(0.18,float(s.get("parry_interval",0.20)))
			var first := maxi(0,ceili((time - 1.3) / interval))
			var preview := float(s.get("parry_warning",0.55 if not hard else 0.48))
			var last := floori((time - 1.0 + preview) / interval)
			for i in range(first,last + 1):
				var until := 1.0 + i * interval - time
				if until > preview or until < -0.3: continue
				var direction: Vector2 = DIRECTIONS[posmod(i + int(s.seed),4)]
				_emit("circle",SIZE * 0.5 + direction * maxf(0,until * float(s.get("parry_speed",145 if not hard else 180))),5,Vector2.ZERO,until <= -float(s.get("parry_window",0.28)) * 0.5 and i not in s.parried,"parried" if i in s.parried else "parry",i)
		2:
			var interval := maxf(0.80,float(s.get("mirror_interval",1.15 if not hard else 0.90)))
			var first := maxi(0,floori((time - 3.0) / interval))
			for i in range(first,first + 4):
				var age := time - i * interval - 0.3
				if age < 0 or age > 2.7: continue
				var rows: Array = ([20,92] if s.get("mercy",false) else MIRROR_OUTER) if (i + int(s.seed)) % 2 == 0 else MIRROR_INNER
				for row in rows:
					if age < 0.65:
						_emit("rect",Vector2(144,row),0,Vector2(284,8),false,"mirror_warning",i)
						continue
					var x := 288 - (age - 0.65) * float(s.get("mirror_speed",220 if not hard else 300))
					_emit("circle",Vector2(x,row),4,Vector2.ZERO,true,"mirror_ink",i)
					_emit("circle",Vector2(288 - x,112 - row),4,Vector2.ZERO,true,"mirror_ink",i)
		3:
			var interval := maxf(0.60,float(s.get("platform_interval",0.80 if not hard else 0.65)))
			var first := maxi(0,floori((time - (3.0 if s.get("mercy",false) else 2.0)) / interval))
			var last := floori((time - 0.3) / interval)
			var warning := 1.0 if s.get("mercy",false) else 0.60 if not hard else 0.55
			var speed := float(s.get("platform_speed",440.0 if not hard else 540.0))
			for i in range(first,last + 1):
				var age := time - 0.3 - i * interval
				var safe_lane := 2 - absi(2 - posmod(i + int(s.seed),4)) if s.get("mercy",false) else posmod(i + int(s.seed),3)
				for lane in range(3):
					if lane == safe_lane or (s.get("mercy",false) and lane != posmod(safe_lane + 1,3)): continue
					var y := float(LANES[lane])
					if age < warning:
						_emit("rect",Vector2(144,y),0,Vector2(284,9),false,"lane_warning",i)
					else:
						for shot in range(1 if s.get("mercy",false) else 3 if hard else 2):
							var flight := age - warning - shot * 0.10
							var x := 288.0 - flight * speed
							if flight >= 0 and x >= -5:
								_emit("circle",Vector2(x,y),5,Vector2.ZERO,true,"lane_ink",i)
		4:
			var period := float(s.get("gravity_period",gravity_period(hard)))
			var age := fposmod(time,period)
			var g: Vector2 = s.gravity
			var extent := Vector2(288,22 if not hard else 26) if g.y != 0 else Vector2(22 if not hard else 26,112)
			var center := SIZE * 0.5 + g * (SIZE - extent) * 0.5
			var activation := 1.35 if s.get("mercy",false) else 0.45
			if age <= activation + 0.40: _emit("rect",center,0,extent,age >= activation,"gravity_edge",int(s.gravity_cycle))
	return _active
func snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for s in states.values(): result.append(s.duplicate(true))
	return result
func apply_frame(frame: Array) -> void:
	var peers: Array[int] = []
	for s in frame: peers.append(int(s.peer_id))
	for peer in states.keys():
		if int(peer) not in peers: remove_peer(int(peer))
	for s in frame:
		var peer := int(s.peer_id)
		if states.has(peer): states[peer] = s.duplicate(true)


static func identity_rect(rect: Rect2, slot: int) -> Rect2:
	var cell := rect.size * 0.5
	return Rect2(rect.position + Vector2(slot % 2, slot / 2) * cell + Vector2(3,3),cell - Vector2(6,6))
func enter_identity(members: Array[BattleParticipant]) -> void:
	var roster: Array = []
	for member in members: roster.append({"peer_id":member.peer_id,"rank":member.slot,"slot":member.slot})
	configure(roster)
	for member in members:
		states[member.peer_id].mode = 5
		states[member.peer_id].position = SIZE * 0.5
		member.position = SIZE * 0.5
func move_identity(member: BattleParticipant, intent: Vector2, delta: float, speed: float) -> void:
	speed *= member.gamble_status.move_multiplier()
	if not states.has(member.peer_id): return
	if member.health > 0: member.position = (member.position + intent.limit_length(1) * speed * delta).clamp(Vector2.ONE * 6,SIZE - Vector2.ONE * 6)
	states[member.peer_id].position = member.position
	states[member.peer_id]["health"] = member.health
func leave_identity(members: Array[BattleParticipant]) -> void:
	for member in members:
		var cell := identity_rect(Rect2(Vector2.ZERO,SIZE),member.slot)
		member.position = (cell.position + member.position / SIZE * cell.size).clamp(Vector2.ONE * 6,SIZE - Vector2.ONE * 6)
	clear()
