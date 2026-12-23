extends RefCounted
const DATA := "res://data/dialogue/chapter1/"
static func confrontation(retry: bool) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"quiet"},{"kind":"party"},{"kind":"camera","position":Vector2(320,180)}]
	if not retry:
		steps.append_array([
			{"kind":"dialogue","file":DATA+"rjay_introduction.json"},
			{"kind":"effect","actor":"Objects/Terminal/Visual","level":1},
			{"kind":"move","actor":"Objects/Rjay","marker":"CinematicMarkers/Scan","seconds":0.7},
			{"kind":"dialogue","file":DATA+"rjay_confrontation.json"}])
	else: steps.append({"kind":"dialogue","file":DATA+"rjay_retry.json"})
	steps.append_array([
		{"kind":"effect","actor":"Objects/ContainmentField/Visual","level":1},
		{"kind":"move","actor":"Objects/Rjay","marker":"CinematicMarkers/Containment","seconds":0.7},
		{"kind":"dialogue","file":DATA+"rjay_battle_intro.json"},
		{"kind":"flags","values":{"rjay_confrontation_seen":true}},
		{"kind":"fade","out":true}])
	return steps
static func after_battle(outcome: String) -> Array[Dictionary]:
	var steps: Array[Dictionary] = [{"kind":"fade","out":false},{"kind":"quiet"},{"kind":"party"},{"kind":"wait","seconds":0.8}]
	if outcome != "killed": steps.append({"kind":"move","actor":"Objects/Rjay","marker":"CinematicMarkers/Rest","seconds":0.7})
	steps.append_array([
		{"kind":"effect","actor":"Objects/ContainmentField/Visual","level":0},
		{"kind":"effect","actor":"Objects/Terminal/Visual","level":0},
		{"kind":"dialogue","file":DATA+"rjay_after_battle.json"},
		{"kind":"effect","actor":"Objects/Terminal/ArchiveDisplay","level":1},
		{"kind":"dialogue","file":DATA+"first_beat_archive_start.json"},
		{"kind":"effect","actor":"Objects/Terminal/ArchiveDisplay","level":2},
		{"kind":"dialogue","file":DATA+"first_beat_archive_word.json"},
		{"kind":"wait","seconds":3.0},
		{"kind":"effect","actor":"Objects/Terminal/ArchiveDisplay","level":3},
		{"kind":"dialogue","file":DATA+"first_beat_archive_failure.json"},
		{"kind":"wait","seconds":0.8},
		{"kind":"flags","values":{"rjay_post_battle_seen":true,"first_beat_vital_clue_seen":true,"first_beat_pulse_restored":true,"chapter_1_complete":true}},
		{"kind":"quiet","enabled":false}])
	return steps
