extends RefCounted
const DATA := "res://data/dialogue/chapter4/lance/"
static func opening() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"effect","actor":"Objects/Environment","level":1},{"kind":"wait","seconds":0.8},{"kind":"dialogue","file":DATA + "opening.json"},{"kind":"flags","values":{"chapter":4,"chapter_4_started":true,"masks_memory_active":false}}]
static func introduction() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"effect","actor":"Objects/Environment","level":2},
		{"kind":"dialogue","file":DATA + "stabilization_lost.json"},
		{"kind":"move","actor":"Objects/Lance","marker":"CinematicMarkers/Lock","seconds":0.4},
		{"kind":"dialogue","file":DATA + "rescue.json"},
		{"kind":"move","actor":"Objects/WorkerA","marker":"CinematicMarkers/EscapeA","seconds":0.8},
		{"kind":"move","actor":"Objects/WorkerB","marker":"CinematicMarkers/EscapeB","seconds":0.8},
		{"kind":"flags","values":{"lance_met":true}},{"kind":"effect","actor":"Objects/Environment","level":0},
		{"kind":"wait","seconds":0.38},{"kind":"move","actor":"Objects/Lance","marker":"CinematicMarkers/Rest","seconds":0.7},{"kind":"dialogue","file":DATA + "introduction.json"}]
static func confrontation(retry: bool) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"}]
	if not retry:
		steps.append({"kind":"dialogue","file":DATA + "confrontation.json"})
		for boss in ["leynard","wilson","rjay","emman","janella","jhanell","james","stanly","renz"]:
			if StoryManager.get_global(boss + "_boss_outcome","") == "killed":
				steps.append({"kind":"dialogue","file":DATA + "killed_history.json"})
				break
	else: steps.append({"kind":"dialogue","file":DATA + "retry.json"})
	steps.append({"kind":"flags","values":{"lance_confrontation_seen":true}})
	steps.append({"kind":"fade","out":true})
	return steps
static func after_battle(outcome: String) -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"wait","seconds":0.95 if outcome == "killed" else 0.35},{"kind":"dialogue","file":DATA + ("after_dead.json" if outcome == "killed" else "after_alive.json")},{"kind":"flags","values":{"lance_post_battle_seen":true,"lance_analysis_open":true}}]
static func analysis() -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"dialogue","file":DATA + "analysis.json"}]
	steps.append({"kind":"dialogue","file":DATA + ("analysis_dead.json" if StoryManager.get_global("lance_boss_outcome","") == "killed" else "analysis_alive.json")})
	steps.append({"kind":"dialogue","file":DATA + "yael_hook.json"})
	steps.append({"kind":"flags","values":{"lance_regional_analysis":true,"lance_vital_query_seen":true,"yael_route_unlocked":true}})
	return steps
