extends RefCounted
const DATA := "res://data/dialogue/chapter1/"
static func introduction() -> Array[Dictionary]:
	return [
		{"kind":"quiet"}, {"kind":"party"},
		{"kind":"face","actor":"Objects/Wilson","direction":Vector2.DOWN},
		{"kind":"dialogue","file":DATA+"wilson_introduction.json"},
		{"kind":"move","actor":"Objects/Wilson","marker":"CinematicMarkers/Scan","seconds":0.7},
		{"kind":"wait","seconds":0.8},
		{"kind":"dialogue","file":DATA+"wilson_scan.json"},
		{"kind":"flags","values":{"wilson_scan_complete":true}},
		{"kind":"quiet","enabled":false}]
static func confrontation(retry: bool) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)}]
	if not retry:
		steps.append_array([
			{"kind":"move","actor":"Objects/Wilson","marker":"CinematicMarkers/Scan","seconds":0.7},
			{"kind":"effect","actor":"Objects/Terminal/Visual","level":1},
			{"kind":"dialogue","file":DATA+"wilson_recheck.json"},
			{"kind":"effect","actor":"Objects/Terminal/Visual","level":2},
			{"kind":"wait","seconds":0.6},
			{"kind":"effect","actor":"Objects/ContainmentField/Visual","level":1},
			{"kind":"dialogue","file":DATA+"wilson_containment.json"}])
	else: steps.append({"kind":"dialogue","file":DATA+"wilson_retry.json"})
	steps.append_array([
		{"kind":"move","actor":"Objects/Wilson","marker":"CinematicMarkers/Containment","seconds":0.7},
		{"kind":"dialogue","file":DATA+"wilson_battle_intro.json"},
		{"kind":"flags","values":{"wilson_confrontation_seen":true}},
		{"kind":"fade","out":true}])
	return steps
static func after_battle(outcome: String) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"fade","out":false},{"kind":"quiet"},{"kind":"party"},{"kind":"wait","seconds":0.8}]
	if outcome != "killed":
		steps.append({"kind":"move","actor":"Objects/Wilson","marker":"CinematicMarkers/Rest","seconds":0.7})
	steps.append_array([
		{"kind":"effect","actor":"Objects/ContainmentField/Visual","level":0},
		{"kind":"effect","actor":"Objects/Terminal/Visual","level":0},
		{"kind":"dialogue","file":DATA+"wilson_after_battle.json"},
		{"kind":"dialogue","file":DATA+"wilson_discovery.json"},
		{"kind":"flags","values":{"wilson_post_battle_seen":true,"rjay_route_unlocked":true}},
		{"kind":"quiet","enabled":false}])
	return steps
