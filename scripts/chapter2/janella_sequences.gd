extends RefCounted
const DATA := "res://data/dialogue/chapter2/"
static func introduction() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)},
		{"kind":"wait","seconds":0.5},{"kind":"dialogue","file":DATA + "janella_introduction.json"},
		{"kind":"flags","values":{"janella_met":true}},{"kind":"quiet","enabled":false}]
static func confrontation(retry: bool) -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)},
		{"kind":"dialogue","file":DATA + ("janella_retry.json" if retry else "janella_confrontation.json")},
		{"kind":"choice","id":"janella_shared_origin","key":"janella_shared_origin_answer","prompt":"What does a shared origin mean to you?","options":[{"id":"unknown","text":"We do not know yet."},{"id":"afraid","text":"We are afraid of losing ourselves."},{"id":"together","text":"We can face the question together."}]},
		{"kind":"dialogue","file":DATA + "janella_answer.json"},{"kind":"effect","actor":"GardenPresentation","level":1},{"kind":"effect","actor":"Objects/Janella/Visual","level":1},{"kind":"wait","seconds":0.6},
		{"kind":"dialogue","file":DATA + "janella_battle_intro.json"},
		{"kind":"flags","values":{"janella_confrontation_seen":true}},{"kind":"fade","out":true}]
static func after_battle(outcome: String) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"fade","out":false},{"kind":"quiet"},{"kind":"party"},{"kind":"wait","seconds":0.6}]
	if outcome != "killed": steps.append({"kind":"effect","actor":"Objects/Janella/Visual","level":0})
	steps.append_array([{"kind":"dialogue","file":DATA + "janella_after_battle.json"},
		{"kind":"dialogue","file":DATA + "janella_origin_record.json"},{"kind":"dialogue","file":DATA + "jhanell_lead.json"},
		{"kind":"flags","values":{"janella_post_battle_seen":true,"connections_singular_origin_clue_seen":true,"jhanell_route_unlocked":true}},
		{"kind":"quiet","enabled":false}])
	return steps
