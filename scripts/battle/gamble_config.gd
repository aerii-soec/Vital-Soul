extends Resource
## Authored universal odds/effects; no route-specific weight overrides.
@export var weights: Dictionary={}
@export var symbols: Dictionary={}
@export var icons: Dictionary={}
@export var lucky_options: Array=[]
@export var lucky_pair_options: Array=[]
@export var unlucky_options: Array=[]
@export_range(0.8,2.0) var spin_seconds: float=1.5
@export var max_guard_charges: int=3
@export var max_fight_bonus: int=4
@export var max_fight_penalty: int=2
@export var max_speed_bonus: float=0.25
@export var max_slow: float=0.22
@export var max_force_resistance: float=0.30
