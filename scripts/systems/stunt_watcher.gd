class_name StuntWatcher
extends Node
## Spots near misses, drifts, jumps and smashes, and adds them to the tip chain.

## A car went by close enough to count.
signal near_missed

@export var truck: Truck
@export var town: Town
@export var chain: TipChain

@export_group("Near miss")
@export var near_miss: TipDef
## Slowest the truck may go.
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var near_miss_speed: float = 14.0
## Widest gap between the truck's middle and the car's middle.
@export_range(2.0, 10.0, 0.1, "suffix:m") var near_miss_gap: float = 5.4

@export_group("Drift")
@export var drift: TipDef
## Seconds of drifting for each tip.
@export_range(0.1, 3.0, 0.05, "suffix:s") var drift_seconds: float = 0.6

@export_group("Jump")
@export var jump: TipDef
## Shortest time in the air that counts. Longer jumps pay in proportion.
@export_range(0.1, 3.0, 0.05, "suffix:s") var jump_seconds: float = 0.45

@export_group("Smash")
## Boost for every smash, 0 to 1.
@export_range(0.0, 1.0, 0.005) var smash_boost: float = 0.025

var enabled: bool = false:
	set(value):
		enabled = value
		set_physics_process(value)

var _cars: Array[Node] = []
var _was_ahead: Dictionary[Node, bool] = {}
var _drifted: float = 0.0


func _ready() -> void:
	_cars = get_tree().get_nodes_in_group(&"cars")
	truck.landed.connect(_on_landed)
	truck.smashed.connect(_on_smashed)
	truck.drift_changed.connect(func(_on: bool) -> void: _drifted = 0.0)
	enabled = false


func _physics_process(delta: float) -> void:
	if truck.drifting:
		_drifted += delta / Engine.time_scale
		if _drifted >= drift_seconds:
			_drifted -= drift_seconds
			chain.add(drift.name_key, drift.value, drift.boost)
	var fast: bool = truck.speed() > near_miss_speed and not truck.airborne
	for node: Node in _cars:
		var car: TownCar = node as TownCar
		var to: Vector3 = truck.to_local(car.global_position)
		var ahead: bool = to.z < 0.0
		if fast and not car.is_smashed and not ahead and _was_ahead.get(car, false) and absf(to.x) < near_miss_gap:
			chain.add(near_miss.name_key, near_miss.value, near_miss.boost)
			near_missed.emit()
		_was_ahead[car] = ahead and to.z > -20.0


func _on_landed(air: float, _impact: float) -> void:
	if enabled and air >= jump_seconds:
		chain.add(jump.name_key, roundi(jump.value * air / jump_seconds), jump.boost)


func _on_smashed(thing: Smashable) -> void:
	if not enabled:
		return
	var hood: NeighborhoodDef = town.hood_at(thing.global_position)
	if hood != null and not hood.smashing_pays:
		truck.add_boost(smash_boost)
		return
	chain.add(thing.def.name_key, thing.def.tip, smash_boost)
