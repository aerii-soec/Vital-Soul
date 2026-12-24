extends Node2D
## One local animation for the whole party. The replicated hit serial is aggregate:
## all participating Souls contribute trails, only confirmed hits produce flashes.
const STRIKES := {
	"will": &"quickdraw-slash",
	"heart": &"blade-beam-slash",
	"mind": &"x-slash",
	"spark": &"spear-thrust",
}
const FLIGHTS := {
	"will": &"holy-lance-flight", "heart": &"water-bolt-flight",
	"mind": &"arcane-bolt-flight", "spark": &"lightning-bolt-flight",
}
const EMBERS := {
	"will": BattleAttackArt.Icon.EMBER, "heart": BattleAttackArt.Icon.BEAD,
	"mind": BattleAttackArt.Icon.GEM, "spark": BattleAttackArt.Icon.SPARK,
}
const COLORS := {
	"will": Color("ffbc59"), "heart": Color("6dedff"),
	"mind": Color("d8a3ff"), "spark": Color("a9fc82"),
}
signal contact
const TRAVEL := 0.115
const CUT := 0.28
const STAGGER := 0.032
var _sheets: Dictionary = {}
var _sources: Array[Node2D] = []
var _fighters: Array[String] = []
var _hits := 0
var _age := 0.0

func _ready() -> void:
	# Cross the gap from the Souls without being covered by the arena's opaque fill.
	z_index = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)

func reset() -> void:
	_sheets.clear()
	finish()

func finish() -> void:
	_sources.clear()
	_fighters.clear()
	_hits = 0
	set_process(false)
	queue_redraw()

func prepare(members: Array) -> void:
	# Warm the small set of occupied identities during the encounter intro.
	for member in members:
		var id := _identity(member)
		if not _sheets.has(id):
			_sheets[id] = PixelSheet.new(STRIKES[id])
			_sheets[id + "_flight"] = PixelSheet.new(FLIGHTS[id])
	_sheets["impact"] = PixelSheet.new(&"hit-spark")
	if members.size() > 1: _sheets["combo"] = PixelSheet.new(&"counter-hit-burst")

func _identity(member: Dictionary) -> String:
	return PlayableCharacters.clean_id(String(member.get("character_id", PlayableCharacters.for_slot(member.slot))))

func strike(members: Array, souls: Node2D, hits: int) -> void:
	_sources.clear()
	_fighters.clear()
	for member in members:
		if int(member.health) <= 0 or int(member.command) != BattleModel.Command.FIGHT: continue
		var id := _identity(member)
		if not _sheets.has(id): continue
		_sources.append(souls.get_node_or_null(str(member.peer_id)))
		_fighters.append(id)
	_hits = mini(hits, _fighters.size())
	_age = 0
	set_process(_hits > 0)
	queue_redraw()

func _process(delta: float) -> void:
	var approaching := _age < TRAVEL
	_age += delta
	if approaching and _age >= TRAVEL and _hits > 0:
		# One contrast change per party volley, even with four staggered cuts.
		contact.emit()
	if _age >= TRAVEL + CUT + (_fighters.size() - 1) * STAGGER:
		finish()
		return
	queue_redraw()

func _draw() -> void:
	for i in range(_fighters.size()):
		var id := _fighters[i]
		var ink: Color = COLORS[id]
		var age := _age - STAGGER * i
		if age < 0 or age >= TRAVEL + CUT: continue
		var source := _sources[i]
		if age < TRAVEL * 1.5 and is_instance_valid(source):
			_draw_path(id, to_local(source.global_position), age / TRAVEL, ink)
		var p := (age - TRAVEL) / CUT
		var at := Vector2(0, (i - (_fighters.size() - 1) * 0.5) * 7)
		# The spear pivot is the grip. Its tip meets the center of the portrait.
		if id == "spark": at.x -= 38
		var slash: PixelSheet = _sheets[id]
		slash.draw_progress(self, p, at, 1.0, ink.lightened(0.42))
	# Center flashes are a count, never an inference about which player did damage.
	for i in range(_hits):
		var p := (_age - TRAVEL - STAGGER * i) / CUT
		var finisher := i == _hits - 1 and _hits > 1
		var burst: PixelSheet = _sheets["combo" if finisher else "impact"]
		burst.draw_progress(self, p, Vector2.ZERO, 0.75 if finisher else 0.5)

func _point(id: String, start: Vector2, t: float, side: int) -> Vector2:
	var normal := start.normalized().orthogonal()
	var spread := sin(t * PI)
	var p := start * (1.0 - t)
	match id:
		"will": p += normal * 32 * spread
		"heart": p -= normal * 22 * sin(t * TAU)
		"mind": p -= normal * 38 * spread * side
		"spark": p += normal * 9 * sin(3 * TAU * t) * spread
	return p

func _draw_path(id: String, start: Vector2, progress: float, ink: Color) -> void:
	var bolt: PixelSheet = _sheets[id + "_flight"]
	var fade := 1.0 - smoothstep(0.95,1.46,progress)
	var t := clampf(progress,0,1)
	for side in ([-1,1] if id=="mind" else [1]):
		var head := _point(id,start,t,side)
		var tangent := head - _point(id,start,t-0.025,side)
		# Each Soul has a different flight sprite, pivot, path and wake.
		for i in range(1,7):
			var u := progress - i * 0.077
			if u < 0 or u > 1: continue
			var at := _point(id,start,u,side)
			at += tangent.normalized().orthogonal() * sin(i*3.6 + progress*8) * 3
			BattleAttackArt.icon(self, EMBERS[id], at, 12-i, _age, Color(ink, fade*(1-i/7.0)))
		draw_set_transform(head.round(), tangent.angle())
		bolt.draw(self, mini(floori(t*bolt.count),bolt.count-1), Vector2.ZERO, 0.78 if id=="mind" else 1.0, Color(1,1,1,fade))
		draw_set_transform(Vector2.ZERO)
