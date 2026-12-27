extends RefCounted
const DATA := "res://data/dialogue/chapter3/"
static func introduction() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)},
		{"kind":"dialogue","file":DATA + "introduction.json"},{"kind":"effect","actor":"Objects/Decoy/Visual","level":0},{"kind":"wait","seconds":0.28},
		{"kind":"flags","values":{"james_met":true}},{"kind":"quiet","enabled":false}]
static func confrontation(retry: bool) -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)},
		{"kind":"dialogue","file":DATA + ("retry.json" if retry else "confrontation.json")},
		{"kind":"dialogue","file":DATA + "battle_intro.json"},{"kind":"flags","values":{"james_confrontation_seen":true}},
		{"kind":"fade","out":true}]
static func after_battle(outcome: String) -> Array[Dictionary]:
	return [{"kind":"fade","out":false},{"kind":"quiet"},{"kind":"party"},
		{"kind":"wait","seconds":0.8 if outcome == "killed" else 0.35},{"kind":"dialogue","file":DATA + ("after_dead.json" if outcome == "killed" else "after_alive.json")},
		{"kind":"flags","values":{"james_post_battle_seen":true}},{"kind":"quiet","enabled":false}]
