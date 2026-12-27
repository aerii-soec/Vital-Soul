extends RefCounted
const DATA := "res://data/dialogue/chapter3/stanly/"
static func introduction() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"flags","values":{"masks_memory_active":true}},{"kind":"camera","position":Vector2(320,160)},
		{"kind":"effect","actor":"Objects/Memory/Architecture","level":1},{"kind":"effect","actor":"Objects/Memory/Audience","level":1},
		{"kind":"wait","seconds":0.6},{"kind":"dialogue","file":DATA + "introduction.json"},
		{"kind":"effect","actor":"Objects/Decoy","level":0},{"kind":"flags","values":{"stanly_met":true}},{"kind":"quiet","enabled":false}]
static func confrontation(retry: bool) -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,160)},
		{"kind":"dialogue","file":DATA + ("retry.json" if retry else "confrontation.json")},{"kind":"dialogue","file":DATA + "battle_intro.json"},
		{"kind":"flags","values":{"stanly_confrontation_seen":true}},{"kind":"fade","out":true}]
static func after_battle(outcome: String) -> Array[Dictionary]:
	return [{"kind":"fade","out":false},{"kind":"quiet"},{"kind":"party"},{"kind":"effect","actor":"Objects/Memory/Audience","level":0},
		{"kind":"wait","seconds":1.15 if outcome == "killed" else 0.35},{"kind":"dialogue","file":DATA + ("after_dead.json" if outcome == "killed" else "after_alive.json")},
		{"kind":"flags","values":{"stanly_post_battle_seen":true}},{"kind":"quiet","enabled":false}]
static func private_memory() -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"flags","values":{"masks_memory_active":true}},
		{"kind":"camera","position":Vector2(360,150)},{"kind":"dialogue","file":DATA + "private_record.json"},
		{"kind":"flags","values":{"masks_jherome_name_discovered":true,"masks_nim_name_discovered":true,"masks_private_box_memory_seen":true,"renz_route_unlocked":true}},
		{"kind":"dialogue","file":DATA + "renz_lead.json"},{"kind":"quiet","enabled":false}]
	if StoryManager.get_global("stanly_boss_outcome","") != "killed": steps.insert(5,{"kind":"dialogue","file":DATA + "known_names.json"})
	return steps
