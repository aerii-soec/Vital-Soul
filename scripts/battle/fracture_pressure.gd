class_name BattleFracturePressure
extends RefCounted
## Reusable battle-only escalation state. Never writes campaign variables.
static func tier(value: float) -> int:
	return 0 if value < 34 else 1 if value < 67 else 2 if value < 90 else 3
static func advance(state: Dictionary, final: bool = false) -> float:
	var value := clampf(float(state.get("pressure",35)) + (2 if state.get("calm",false) else 6),0,100)
	if final: value = maxf(90,value)
	state["pressure"] = value
	return value
static func stabilize(state: Dictionary, amount: float = 18) -> float:
	var value := clampf(float(state.get("pressure",35)) - amount,0,100)
	state["pressure"] = value
	return value
