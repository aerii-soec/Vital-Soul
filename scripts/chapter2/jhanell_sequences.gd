extends RefCounted
const DATA := "res://data/dialogue/chapter2/"
static func approach() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"dialogue","file":DATA + "jhanell_approach.json"},{"kind":"flags","values":{"jhanell_approach_seen":true}},{"kind":"quiet","enabled":false}]
static func introduction() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)},
		{"kind":"effect","actor":"Objects/Jhanell/Visual","level":1},{"kind":"wait","seconds":0.7},
		{"kind":"dialogue","file":DATA + "jhanell_introduction.json"},{"kind":"flags","values":{"jhanell_met":true}},
		{"kind":"quiet","enabled":false}]
static func confrontation(retry: bool) -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)},
		{"kind":"dialogue","file":DATA + ("jhanell_retry.json" if retry else "jhanell_confrontation.json")},
		{"kind":"choice","id":"jhanell_identity","key":"jhanell_identity_answer","prompt":"What makes you separate?","options":[{"id":"choices","text":"Our choices belong to us."},{"id":"names","text":"Our names and memories."},{"id":"fear","text":"We are afraid of losing that."}]},
		{"kind":"dialogue","file":DATA + "jhanell_answer.json"},{"kind":"effect","actor":"SanctuaryPresentation","level":1},
		{"kind":"effect","actor":"Objects/Jhanell/Visual","level":2},{"kind":"wait","seconds":0.7},
		{"kind":"dialogue","file":DATA + "jhanell_battle_intro.json"},{"kind":"flags","values":{"jhanell_confrontation_seen":true}},
		{"kind":"fade","out":true}]
static func after_battle(outcome: String) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"fade","out":false},{"kind":"quiet"},{"kind":"party"},
		{"kind":"effect","actor":"SanctuaryPresentation","level":0},{"kind":"wait","seconds":0.7}]
	if outcome != "killed": steps.append({"kind":"effect","actor":"Objects/Jhanell/Visual","level":1})
	steps.append_array([{"kind":"dialogue","file":DATA + "jhanell_after_battle.json"},
		{"kind":"dialogue","file":DATA + "jhanell_revelation.json"},{"kind":"wait","seconds":1.4},
		{"kind":"dialogue","file":DATA + "jhanell_truth_context.json"},{"kind":"wait","seconds":0.45},{"kind":"dialogue","file":DATA + "jhanell_janella_reaction.json"},
		{"kind":"wait","seconds":1.05 if outcome == "killed" else 0.35},{"kind":"dialogue","file":DATA + "masks_lead.json"},
		{"kind":"flags","values":{"jhanell_post_battle_seen":true,"connections_origin_truth_seen":true,"chapter_2_complete":true}},
		{"kind":"wait","seconds":0.2},{"kind":"quiet","enabled":false}])
	return steps
