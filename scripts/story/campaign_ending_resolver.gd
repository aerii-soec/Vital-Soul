extends RefCounted
## One host-side mapping. Never derives a route from choices or Gamble.
const IDS := ["vital_soul", "one_soul", "four_souls", "dead_pulse"]
const ROUTE_ENDINGS := {"pacifist":["vital_soul"],"neutral":["one_soul","four_souls"],"genocide":["dead_pulse"]}
const PULSE := {"vital_soul":"distributed", "one_soul":"stable", "four_souls":"unstable", "dead_pulse":"dying"}
static func resolve(globals: Dictionary, outcome: String, state: Dictionary, final_complete: bool) -> String:
	if not final_complete: return ""
	var route := String(CampaignRoutes.classify(globals).route)
	if route != String(state.get("vital_route", "")): return ""
	match route:
		"pacifist":
			if outcome == "peaceful" and state.get("vital_affirmed", false) and float(state.get("coexistence", 0)) >= 100: return "vital_soul"
		"neutral":
			if outcome != "defeated" or not state.get("vital_decision_complete", false): return ""
			var unanimous := true
			for identity in PlayableCharacters.IDS:
				if globals.get("vital_consent_" + identity, "") != "become": unanimous = false
			var expected := "one_soul" if unanimous else "four_souls"
			if state.get("vital_ending", "") == expected: return expected
		"genocide":
			if outcome == "killed": return "dead_pulse"
	return ""
static func valid_saved(globals: Dictionary) -> bool:
	var ending := String(globals.get("campaign_ending", ""))
	var route := String(CampaignRoutes.classify(globals).route)
	if not globals.get("vital_battle_complete",false) or ending not in ROUTE_ENDINGS.get(route,[]): return false
	var outcome := String(globals.get("vital_boss_outcome",""))
	if route=="pacifist": return outcome=="peaceful" and globals.get("true_ending_complete",false)
	if route=="genocide": return outcome=="killed"
	if outcome!="defeated": return false
	var unanimous := true
	for identity in PlayableCharacters.IDS:
		if globals.get("vital_consent_"+identity,"")!="become": unanimous=false
	return ending==("one_soul" if unanimous else "four_souls")
