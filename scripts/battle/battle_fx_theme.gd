class_name BattleFXTheme
extends RefCounted
## Encounter-local palette and active sheets, shared across all Souls.
## The offset is the source pivot relative to the center of the portrait area.
const STYLES := {
	&"dummy": [Color("f4bc74"), &"attack-glint", Vector2(16,-4), &"hit-spark"],
	&"leynard": [Color("ffbd76"), &"cooking-simmer", Vector2(23,15), &"metal-clang"],
	&"wilson": [Color("79ecf2"), &"scanner-sweep", Vector2(0,8), &"bullet-impact"],
	&"rjay": [Color("b4a1ff"), &"lightning-cast", Vector2(26,1), &"lightning-bolt-impact"],
	&"emman": [Color("fa87cd"), &"music-notes", Vector2(31,10), &"punch-hit"],
	&"janella": [Color("67dff2"), &"water-cast", Vector2(28,0), &"water-bolt-impact"],
	&"jhanell": [Color("a9e197"), &"nature-cast", Vector2(-27,4), &"thorn-shot-impact"],
	&"james": [Color("f2ac67"), &"shadow-cast", Vector2(25,0), &"shuriken-impact"],
	&"stanly": [Color("ffbadc"), &"angel-feathers", Vector2(27,-14), &"magic-hit"],
	&"renz": [Color("f7c282"), &"power-up-aura", Vector2(0,22), &"rock-shatter"],
	&"lance": [Color("ff8952"), &"fire-cast", Vector2(30,4), &"forge-sparks"],
	&"yael": [Color("c7a1ff"), &"gravity-well", Vector2.ZERO, &"arcane-bolt-impact"],
	&"yhuan": [Color("abdafa"), &"ice-cast", Vector2(-25,-4), &"ice-shard-impact"],
	&"jherome": [Color("c5a4e6"), &"shadow-tendrils", Vector2(26,14), &"shadow-bolt-impact"],
	&"jherome_pacifist": [Color("ebce90"), &"holy-cast", Vector2(26,-6), &"perfect-parry-flash"],
	&"jherome_genocide": [Color("f28aad"), &"void-implosion", Vector2(24,0), &"shadow-bolt-impact"],
	&"nim": [Color("e0b8ff"), &"magic-circle", Vector2(0,14), &"holy-lance-impact"],
	&"vital_pacifist": [Color("fff0bb"), &"angelic-wings", Vector2.ZERO, &"perfect-parry-flash"],
	&"vital_neutral": [Color("c2baff"), &"arcane-cast", Vector2(24,0), &"counter-hit-burst"],
	&"vital_genocide": [Color("ee8395"), &"void-implosion", Vector2.ZERO, &"crit-hit"],
}

const FLIGHTS := {
	&"dummy": &"fireball-flight", &"leynard": &"shuriken-flight",
	&"wilson": &"plasma-bolt-flight", &"rjay": &"lightning-bolt-flight",
	&"emman": &"arcane-bolt-flight", &"janella": &"water-bolt-flight",
	&"jhanell": &"thorn-shot-flight", &"james": &"shadow-bolt-flight",
	&"stanly": &"holy-lance-flight", &"renz": &"fireball-flight", &"lance": &"fireball-flight",
	&"yael": &"arcane-bolt-flight", &"yhuan": &"ice-shard-flight",
	&"jherome": &"shadow-bolt-flight", &"jherome_pacifist": &"holy-lance-flight",
	&"jherome_genocide": &"shadow-bolt-flight", &"nim": &"arcane-bolt-flight",
	&"vital_pacifist": &"holy-lance-flight", &"vital_neutral": &"lightning-bolt-flight",
	&"vital_genocide": &"shadow-bolt-flight",
}

var id: StringName
var ink: Color
var cast: PixelSheet
var pivot_offset: Vector2
var impact: PixelSheet
var flight: PixelSheet
var lane: PixelSheet

func _init(enemy: BattleEnemyDefinition, state: Dictionary) -> void:
	id = enemy.enemy_id
	if id == &"jherome":
		var route := String(state.get("enemy_state", {}).get("route_variant", ""))
		if route in ["genocide", "pacifist"]: id = StringName("jherome_" + route)
	var style: Array = STYLES.get(id, STYLES[&"dummy"])
	ink = style[0]
	cast = PixelSheet.new(style[1])
	pivot_offset = style[2]
	impact = PixelSheet.new(style[3])
	if FLIGHTS.has(id): flight = PixelSheet.new(FLIGHTS[id])
	if id in [&"wilson", &"rjay"]: lane = PixelSheet.new(&"laser-beam")
	if id == &"lance": lane = PixelSheet.new(&"ground-flames")
