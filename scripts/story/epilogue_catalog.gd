extends RefCounted
## Compact data, using existing room artwork. No explorable post-game scenes.
const PATH := "res://data/endings/epilogues.json"
static func beats(ending: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for raw in data.get("beats", []):
		if raw.get("ending", "") != ending: continue
		if raw.has("protagonist") and (raw.protagonist!="vital" or ending!="one_soul"): continue
		if raw.has("route") and raw.route != StoryManager.get_global("campaign_route", ""): continue
		if raw.has("boss_alive"):
			var boss := String(raw.boss_alive)
			if not StoryManager.get_global(boss + "_boss_complete", false) or StoryManager.get_global(boss + "_boss_outcome", "") not in ["peaceful", "victory", "defeated"]: continue
		if raw.has("boss_dead") and StoryManager.get_global(String(raw.boss_dead) + "_boss_outcome", "") != "killed": continue
		if raw.has("condition") and not StoryManager.check_condition(raw.condition): continue
		result.append(raw.duplicate(true))
	return result
