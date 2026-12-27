extends RefCounted
const DATA := "res://data/dialogue/chapter2/"
static func introduction() -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)},{"kind":"effect","actor":"Objects/Emman/Visual","level":8},{"kind":"wait","seconds":0.8},{"kind":"dialogue","file":DATA + "performance.json"}]
	for arms in range(7,-1,-1):
		steps.append({"kind":"effect","actor":"Objects/Emman/Visual","level":arms})
		steps.append({"kind":"wait","seconds":0.52 if arms == 1 else 0.12})
	steps.append_array([{"kind":"wait","seconds":0.22},{"kind":"dialogue","file":DATA + "introduction.json"},{"kind":"effect","actor":"Objects/Emman/Visual","level":4},{"kind":"dialogue","file":DATA + "experiment.json"},{"kind":"flags","values":{"emman_met":true}},{"kind":"quiet","enabled":false}])
	return steps
static func confrontation(retry: bool) -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)},{"kind":"effect","actor":"Objects/Emman/Visual","level":9},{"kind":"dialogue","file":DATA + ("retry.json" if retry else "confrontation.json")},{"kind":"move","actor":"Objects/Emman","marker":"CinematicMarkers/Containment","seconds":0.6},{"kind":"dialogue","file":DATA + "battle_intro.json"},{"kind":"flags","values":{"emman_confrontation_seen":true}},{"kind":"fade","out":true}]
static func after_battle(outcome: String) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"fade","out":false},{"kind":"quiet"},{"kind":"party"},{"kind":"wait","seconds":1.0 if outcome == "killed" else 0.35}]
	if outcome != "killed":
		steps.append({"kind":"effect","actor":"Objects/Emman/Visual","level":0})
		steps.append({"kind":"move","actor":"Objects/Emman","marker":"CinematicMarkers/Rest","seconds":0.6})
	steps.append_array([{"kind":"dialogue","file":DATA + "after_battle.json"},{"kind":"wait","seconds":0.5},{"kind":"dialogue","file":DATA + "harmonic_record.json"},{"kind":"dialogue","file":DATA + "janella_lead.json"},{"kind":"flags","values":{"emman_post_battle_seen":true,"connections_shared_root_discovered":true,"janella_route_unlocked":true}},{"kind":"quiet","enabled":false}])
	return steps
