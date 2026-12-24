extends RefCounted
## Local typewriter accents. Portrait identities are stable across languages.
const VOICES := {
	"leynard": [&"blip_warm", 0.78], "dummy": [&"blip_soft", 0.92],
	"wilson": [&"blip_robot", 0.88], "rjay": [&"blip_robot", 1.19],
	"emman": [&"blip_bright", 0.92], "janella": [&"blip_soft", 1.18],
	"jhanell": [&"blip_warm", 1.11], "james": [&"blip_dark", 1.17],
	"stanly": [&"blip_bright", 1.09], "renz": [&"blip_warm", 0.68],
	"lance": [&"blip_robot", 0.72], "yael": [&"blip_soft", 0.82],
	"yhuan": [&"blip_dark", 1.25], "jherome": [&"blip_dark", 0.82],
	"nim": [&"blip_bright", 0.83], "vital": [&"blip_dark", 0.96],
	"will": [&"blip_warm", 0.95], "heart": [&"blip_soft", 1.08],
	"mind": [&"blip_robot", 1.02], "spark": [&"blip_bright", 1.23],
	"nessa": [&"blip_warm", 1.08], "orrin": [&"blip_warm", 0.87],
	"tavi": [&"blip_bright", 1.14], "mara": [&"blip_soft", 1.04],
	"pella": [&"blip_bright", 1.02], "rook": [&"blip_warm", 0.91],
	"iona": [&"blip_soft", 1.16], "attendant": [&"blip_soft", 0.98],
	"steward": [&"blip_warm", 0.84], "caretaker": [&"blip_soft", 0.93],
	"shelter_keeper": [&"blip_warm", 0.88], "trial_keeper": [&"blip_dark", 1.04],
	"worker": [&"blip_warm", 1.02], "mason": [&"blip_warm", 0.85],
	"technician": [&"blip_robot", 1.09], "repair_worker": [&"blip_soft", 0.89]
}
var _actor := ""
var _voice := &""
var _pitch := 1.0
var _next := 0

func speaker(actor: String, expression: String, opening: bool) -> void:
	if actor != _actor:
		stop()
		if not actor.is_empty() and not opening: AudioManager.play_event(&"dialogue_portrait")
		_actor = actor
	var profile: Array = VOICES.get(actor, [&"", 1.0])
	_voice = profile[0]
	_pitch = float(profile[1]) * float({"sad":0.91, "happy":1.06, "worried":1.03, "angry":0.95}.get(expression, 1.0))

func tick(line: String, start: int, end: int) -> void:
	if _voice == &"" or end <= start or end - start > 6: return
	var now := Time.get_ticks_msec()
	for i in range(maxi(0, start), mini(end, line.length())):
		var ch := line[i]
		if ch in ".!?…": _next = now + 205
		elif ch in ",:;—": _next = now + 140
		elif now >= _next and not ch.strip_edges().is_empty() and ch not in "\"'‘’“”()[]-*":
			AudioManager.play_event(_voice, 0.0, _pitch)
			_next = now + 95

func stop() -> void:
	if _voice != &"": AudioManager.effects.stop(_voice)
	_next = Time.get_ticks_msec() + 85
