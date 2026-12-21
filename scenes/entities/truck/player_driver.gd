class_name PlayerDriver
extends Node
## Feeds the player's stick, triggers and keys into the truck above it.

## Shapes the stick: above 1 gives finer control near the center.
@export_range(1.0, 3.0, 0.05) var stick_curve: float = 1.3

## Off on the title and results screens.
var enabled: bool = true:
	set(value):
		enabled = value
		if not value and _truck != null:
			_truck.throttle = 0.0
			_truck.brake = 0.0
			_truck.steer = 0.0
			_truck.want_drift = false
			_truck.want_boost = false

@onready var _truck: Truck = get_parent() as Truck


func _physics_process(_delta: float) -> void:
	if not enabled:
		return
	var raw: float = Input.get_axis(&"steer_left", &"steer_right")
	_truck.steer = signf(raw) * pow(absf(raw), stick_curve)
	_truck.throttle = Input.get_action_strength(&"accelerate")
	_truck.brake = Input.get_action_strength(&"brake")
	_truck.want_drift = Input.is_action_pressed(&"drift")
	_truck.want_boost = Input.is_action_pressed(&"boost")
