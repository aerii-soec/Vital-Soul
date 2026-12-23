extends RefCounted
const DATA := "res://data/dialogue/chapter3/renz/"
static func introduction() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,165)},
		{"kind":"move","actor":"Objects/Renz","marker":"CinematicMarkers/Impact","seconds":0.35},
		{"kind":"effect","actor":"Objects/TargetA","level":1},{"kind":"wait","seconds":0.25},
		{"kind":"effect","actor":"Objects/TargetB","level":0},{"kind":"move","actor":"Objects/Renz","marker":"CinematicMarkers/Reset","seconds":0.45},
		{"kind":"dialogue","file":DATA + "introduction.json"},{"kind":"flags","values":{"renz_met":true}},{"kind":"quiet","enabled":false}]
static func confrontation(retry: bool) -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,165)},
		{"kind":"dialogue","file":DATA + ("retry.json" if retry else "confrontation.json")},{"kind":"dialogue","file":DATA + "battle_intro.json"},
		{"kind":"flags","values":{"renz_confrontation_seen":true}},{"kind":"fade","out":true}]
static func after_battle(outcome: String) -> Array[Dictionary]:
	return [{"kind":"fade","out":false},{"kind":"quiet"},{"kind":"party"},
		{"kind":"dialogue","file":DATA + ("after_dead.json" if outcome == "killed" else "after_alive.json")},
		{"kind":"flags","values":{"renz_post_battle_seen":true,"renz_trial_archive_open":true}},{"kind":"quiet","enabled":false}]
static func archive_reveal() -> Array[Dictionary]:
	return [{"kind":"quiet"},{"kind":"party"},{"kind":"flags","values":{"masks_memory_active":true}},
		{"kind":"camera","position":Vector2(320,160)},{"kind":"dialogue","file":DATA + "archive_heading.json"},
		{"kind":"dialogue","file":DATA + "vital_name.json"},{"kind":"wait","seconds":1.3},
		{"kind":"dialogue","file":DATA + "vital_individual.json"},{"kind":"dialogue","file":DATA + "erasure.json"},
		{"kind":"dialogue","file":DATA + "fractures_hook.json"},
		{"kind":"flags","values":{"masks_vital_subject_discovered":true,"masks_vital_individual_confirmed":true,"masks_vital_erasure_confirmed":true,"chapter_3_complete":true,"chapter_4_unlocked":true}}]
