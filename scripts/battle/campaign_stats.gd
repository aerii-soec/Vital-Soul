extends RefCounted
## Derived from the host campaign; no separate progression counter to save or reconcile.
const TIERS := [
	{"chapter":1,"max_health":25,"fight_damage":2},
	{"chapter":2,"max_health":28,"fight_damage":3},
	{"chapter":3,"max_health":30,"fight_damage":4},
	{"chapter":4,"max_health":32,"fight_damage":5},
	{"chapter":5,"max_health":40,"fight_damage":8},
]
static func for_campaign(globals: Dictionary) -> Dictionary:
	var chapter := 1
	for completed in range(1,5):
		if globals.get("chapter_%d_complete" % completed,false): chapter = completed + 1
	return TIERS[chapter - 1].duplicate()
