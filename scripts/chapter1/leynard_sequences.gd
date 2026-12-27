extends RefCounted
## Small scene-specific sequence data. All dialogue remains in DialogueManager JSON.
const DATA := "res://data/dialogue/chapter1/"
static func confrontation(retry: bool) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [
		{"kind":"quiet"}, {"kind":"camera", "position":Vector2(320,172)},
		{"kind":"party"}]
	if not retry:
		steps.append_array([
			{"kind":"effect", "actor":"Objects/Regulator/Visual", "level":1}, {"kind":"wait", "seconds":0.65},
			{"kind":"face", "actor":"Objects/Leynard", "direction":Vector2.UP},
			{"kind":"effect", "actor":"Objects/Regulator/Visual", "level":2},
			{"kind":"effect", "actor":"Objects/LampLeft/Visual", "level":1},
			{"kind":"effect", "actor":"Objects/LampRight/Visual", "level":1},
			{"kind":"wait", "seconds":0.55},
			{"kind":"flags", "values":{"hearthbeat_regulator_event_seen":true}},
			{"kind":"move", "actor":"Objects/Leynard", "marker":"CinematicMarkers/CheckDevice", "seconds":1.2},
			{"kind":"face", "actor":"Objects/Leynard", "direction":Vector2.UP}, {"kind":"wait", "seconds":0.45},
			{"kind":"dialogue", "file":DATA+"regulator_reaction.json"},
			{"kind":"move", "actor":"Objects/Mara", "marker":"CinematicMarkers/MaraSafe", "seconds":0.6},
			{"kind":"move", "actor":"Objects/Pella", "marker":"CinematicMarkers/PellaSafe", "seconds":0.6},
			{"kind":"move", "actor":"Objects/Rook", "marker":"CinematicMarkers/RookSafe", "seconds":0.6},
			{"kind":"camera", "position":Vector2(320,180)},
			{"kind":"face", "actor":"Objects/Leynard", "direction":Vector2.DOWN},
			{"kind":"dialogue", "file":DATA+"leynard_pattern.json"},
			{"kind":"face", "actor":"Objects/Leynard", "direction":Vector2.UP}, {"kind":"wait","seconds":0.55},
			{"kind":"face", "actor":"Objects/Leynard", "direction":Vector2.DOWN},
			{"kind":"choice", "id":"leynard_confrontation", "key":"leynard_confrontation_response", "prompt":"What do you tell Leynard?", "options":[
				{"id":"innocent", "text":"We did not mean to."}, {"id":"uncertain", "text":"We are frightened too."},
				{"id":"help", "text":"Help us understand."}, {"id":"move", "text":"Let us through."}]},
			{"kind":"dialogue", "file":DATA+"leynard_decision.json"}])
	else:
		steps.append({"kind":"dialogue", "file":DATA+"leynard_retry.json"})
	steps.append_array([
		{"kind":"move", "actor":"Objects/Leynard", "marker":"CinematicMarkers/Challenge", "seconds":0.9},
		{"kind":"face", "actor":"Objects/Leynard", "direction":Vector2.DOWN}, {"kind":"wait", "seconds":0.65},
		{"kind":"dialogue", "file":DATA+"leynard_apology.json"},
		{"kind":"flags", "values":{"leynard_confrontation_seen":true}},
		{"kind":"fade", "out":true}])
	return steps

static func after_battle(outcome: String) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [
		{"kind":"fade", "out":false}, {"kind":"quiet"},
		{"kind":"camera", "position":Vector2(320,180)}, {"kind":"party"},

		{"kind":"wait","seconds":1.1 if outcome == "killed" else 0.35}, {"kind":"dialogue", "file":DATA+"leynard_after_battle.json"},
		{"kind":"effect", "actor":"Objects/Regulator/Visual", "level":0}, {"kind":"wait", "seconds":0.6},
		{"kind":"dialogue", "file":DATA+"wilson_lead.json"},
		{"kind":"flags", "values":{"leynard_post_battle_seen":true,"wilson_route_unlocked":true}},
		{"kind":"quiet", "enabled":false}]

	if outcome != "killed":
		steps.insert(4, {"kind":"move", "actor":"Objects/Leynard", "marker":"CinematicMarkers/Rest", "seconds":0.75})
		steps.insert(5, {"kind":"face", "actor":"Objects/Leynard", "direction":Vector2.DOWN})
	return steps
