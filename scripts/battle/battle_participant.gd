class_name BattleParticipant
extends RefCounted
## Battle-only values. World identity/state stay in the persistent World/StoryManager.
const DEBUG_MAX_HEALTH: int = 2500 # Retained debug value; enabled explicitly on Controller.
var peer_id: int
var character_id: String = "will"
var player_id: String
var display_name: String
var slot: int
var max_health: int = 25
var fight_damage: int = 2
var stat_chapter: int = 1
var health: int = 25
var gamble: Dictionary = {}
var gamble_status = preload("res://scripts/battle/gamble_status.gd").new()
var command: int = -1
var act_id: StringName = &""
var defending: bool = false
var defend_charges := -1
var position: Vector2
var puppet_escape := Vector2.RIGHT
var puppet_grab := 0.0
var puppet_immunity := 0.0
var charm_remaining := 0.0
var charm_immunity := 0.0
var charm_target := Vector2.ZERO
var morph_grace := 0.0
var fractured_guard := 0.0
var fracture_slow := 0.0
var bracing := false
var focused := false
var focus_action_cooldown := 0.0
var hit_cooldown: float = 0.0
var resonance_mode: int = 0
var phased := false
var phase_cooldown := 0.0
var orbit_cooldown := 0.0
var transition_grace := 0.0
var orbit_angle := 0.0
var orbit_radius := 34.0
var orbit_ring := 1

func to_wire() -> Dictionary:
	return {"peer_id": peer_id, "player_id": player_id, "name": display_name,
		"slot": slot, "character_id": character_id, "health": health, "hit_invulnerable":health > 0 and hit_cooldown > 0, "max_health":max_health, "fight_damage":fight_damage, "stat_chapter":stat_chapter, "gamble": gamble.duplicate(true), "gamble_status":gamble_status.snapshot(), "command": command,
		"defending": defending, "position": position, "act_id": String(act_id),
		"resonance_mode": resonance_mode, "phased": phased, "focused": focused,"bracing": bracing,"fractured_guard": fractured_guard > 0,"fracture_slow":fracture_slow > 0,"charmed": charm_remaining > 0,"puppet_grab":puppet_grab > 0}
