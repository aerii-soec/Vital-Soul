extends RefCounted
## Battle-only fields. No serialization into campaign saves.
var fight_bonus := 0
var fight_penalty := 0
var guard_charges := 0
var guard_fraction := 0.5
var guard_carry := 0.0
var speed_bonus := 0.0
var slow := 0.0
var force_resistance := 0.0
var fragile := false
var weak_guard := false
func move_multiplier() -> float: return clampf((1.0+speed_bonus)*(1.0-slow),0.78,1.25)
func force_multiplier() -> float: return 1.0-clampf(force_resistance,0,0.3)
func finish_dodge() -> void:
	guard_charges=0
	guard_fraction=0.5
	guard_carry=0
	speed_bonus=0
	slow=0
	force_resistance=0
	fragile=false
	weak_guard=false
func clear() -> void:
	finish_dodge()
	fight_bonus=0
	fight_penalty=0
func incoming_damage(amount: int) -> int:
	var damage:=maxi(0,amount)+(1 if fragile else 0)
	if guard_charges>0:
		guard_charges-=1
		var fraction:=minf(0.9,guard_fraction+(0.25 if weak_guard else 0.0))
		var scaled:=damage*fraction+guard_carry
		damage=floori(scaled)
		guard_carry=scaled-damage
	return damage
func snapshot() -> Dictionary:
	return {"fight_bonus":fight_bonus,"fight_penalty":fight_penalty,"guard":guard_charges,"speed":speed_bonus,"slow":slow,"resistance":force_resistance,"fragile":fragile,"weak_guard":weak_guard}
