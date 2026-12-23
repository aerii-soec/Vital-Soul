class_name CampaignRoutes
extends RefCounted
## Derived only from the host campaign's twelve pre-Jherome major encounters.
const BOSSES := ["leynard","wilson","rjay","emman","janella","jhanell","james","stanly","renz","lance","yael","yhuan"]
const NONLETHAL := ["peaceful","victory"]
static func classify(globals: Dictionary) -> Dictionary:
	var killed := 0
	var completed := 0
	for boss in BOSSES:
		var outcome := String(globals.get(boss + "_boss_outcome",""))
		if outcome == "killed": killed += 1
		if bool(globals.get(boss + "_boss_complete",false)) and (outcome == "killed" or outcome in NONLETHAL): completed += 1
	# Missing/contradictory encounter records never count as a surviving completed boss.
	var route := "pending"
	if completed == BOSSES.size(): route = "pacifist" if killed == 0 else "genocide" if killed == BOSSES.size() else "neutral"
	return {"route":route,"killed":killed,"completed":completed}
