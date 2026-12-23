extends Node2D
## Under the original portrait. A windup never guesses a target or the next pattern.
const I := BattleAttackArt.Icon
const MOTES := {
	&"dummy": I.EMBER, &"leynard": I.CLOCHE, &"wilson": I.NUT, &"rjay": I.BOLT, &"emman": I.NOTE,
	&"janella": I.BEAD, &"jhanell": I.FLOWER, &"james": I.MIRROR, &"stanly": I.FEATHER,
	&"renz": I.ROCK, &"lance": I.FIRE, &"yael": I.STAR, &"yhuan": I.TEAR,
	&"jherome": I.NIB, &"jherome_genocide": I.INK, &"jherome_pacifist": I.PAGE, &"nim": I.MOON,
	&"vital_pacifist": I.WING, &"vital_neutral": I.PRISM, &"vital_genocide": I.SHARD,
}
var theme: BattleFXTheme
var _windup := 0.0
var _duration := 0.0
var _transition := 0.0
var _final := false
var _phase := -1
var _tier := -1
var _hp_max := 1
var _completed := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(false)

func reset() -> void:
	theme = null
	_tier = -1
	_phase = -1
	_completed = false
	_duration = 0.0
	_transition = 0.0
	set_process(false)
	queue_redraw()

func present(state: Dictionary, enemy: BattleEnemyDefinition) -> void:
	if theme == null:
		theme = BattleFXTheme.new(enemy, state)
		_hp_max = enemy.health + enemy.health_per_extra_player * maxi(0, state.members.size() - 1)
	var tier := _stage(state, enemy)
	var completed := bool(state.get("final_attack_completed", false))
	if _tier >= 0 and (tier != _tier or completed and not _completed):
		_transition = 0.52
	_completed = completed
	_tier = tier
	var phase := int(state.phase)
	if phase != _phase:
		_phase = phase
		_duration = 0.0
		if phase == BattleModel.Phase.ENEMY_ATTACK:
			_final = state.get("final_attack_pending", false)
			_duration = 1.8 if _final else 0.8
			_windup = clampf(_duration - float(state.get("remaining", _duration)), 0.0, _duration)
		queue_redraw()
	set_process(_duration > 0.0 or _transition > 0.0)

func _stage(state: Dictionary, enemy: BattleEnemyDefinition) -> int:
	var data: Dictionary = state.get("enemy_state", {})
	var ratio := float(state.get("enemy_health", _hp_max)) / maxi(_hp_max, 1)
	match theme.id:
		&"yael": return BattleYael.tier(float(data.get("awakening", 0)))
		&"yhuan": return BattleYhuan.tier(float(data.get("tension", 0)))
		&"nim": return int(data.get("nim_phase", 1))
		&"vital_genocide": return int(ratio <= 0.7) + int(ratio <= 0.4)
		&"vital_neutral": return int(state.turn >= 3) + int(state.turn >= 5)
		&"vital_pacifist", &"jherome_pacifist": return int(data.get("peace_step", 0))
	return int(enemy.aggressive_threshold > 0 and ratio <= enemy.aggressive_threshold)

func _process(delta: float) -> void:
	_transition = maxf(0, _transition - delta)
	_windup += delta
	if _windup >= _duration: _duration = 0.0
	if _duration <= 0.0 and _transition <= 0.0: set_process(false)
	queue_redraw()

func _draw() -> void:
	if theme == null: return
	var mote: int = MOTES.get(theme.id, I.STAR)
	if _transition > 0:
		var t := 1.0 - _transition / 0.52
		var burst := theme.impact
		var zoom := minf(1, get_parent().size.y / burst.cell.y)
		for side in [-1,1]:
			var anchor := Vector2(side * 32, 0) + (burst.pivot - burst.cell * 0.5) * zoom
			burst.draw_progress(self,t,anchor,zoom)
			for i in range(5):
				var span := 68 + i * 17 % 40
				var reach := 15.0 + span * (1.0 - pow(1.0-t,2))
				var at := Vector2(side*reach,(i-2) * (6+t*4))
				BattleAttackArt.icon(self,mote,at,13-6*t,t,Color(1,1,1,1-t))
	if _duration <= 0: return
	var p := _windup / _duration
	var envelope := minf(1.0, (1.0 - p) * 7)
	var scale_factor := minf(1.0, (get_parent().size.y + 8.0) / theme.cast.cell.y)
	theme.cast.draw_progress(self, p, theme.pivot_offset, scale_factor, Color(Color.WHITE, envelope))
	var count := 10 if _final else 5
	for i in range(count):
		var travel := fposmod(i * 0.381 + p * (2.0 if _final else 1.0), 1.0)
		var orbit := Vector2.from_angle(i * TAU / count + p * (PI if _final else 0.7))
		var x := lerpf(96 if _final else 60, 13, travel)
		var at := (orbit * Vector2(x, 24 - 11 * travel)).round()
		var glow := sin(travel * PI) * envelope
		BattleAttackArt.icon(self,mote,at,7 + 5*travel if _final else 8,_windup,Color(1,1,1,glow))
	if _final and theme.flight != null:
		var stream := theme.flight
		var frame := floori(_windup / stream.seconds) % stream.count
		var x := roundf(31 + 85 * (1 - smoothstep(0, 0.84, p)) + 25 * smoothstep(0.84, 1, p))
		for side in [-1,1]:
			draw_set_transform(Vector2(x*side,0), PI if side>0 else 0)
			stream.draw(self,frame,Vector2.ZERO,0.8,Color(1,1,1,envelope))
		draw_set_transform(Vector2.ZERO)
