class_name VehicleDef
extends Resource
## How a truck drives. One .tres per truck in assets/data/vehicles/.

@export_group("Speed")
## Top speed on the flat without boost.
@export_range(5.0, 80.0, 0.5, "suffix:m/s") var top_speed: float = 29.0
## Top speed in reverse.
@export_range(2.0, 40.0, 0.5, "suffix:m/s") var reverse_speed: float = 12.0
## Push at a standstill. acceleration_curve shapes it from there.
@export_range(1.0, 80.0, 0.5, "suffix:m/s²") var acceleration: float = 21.0
## Push left at each share of top speed: x is speed (0 to 1), y is the share of acceleration.
@export var acceleration_curve: Curve
## Slowdown with the brake held.
@export_range(1.0, 100.0, 0.5, "suffix:m/s²") var braking: float = 42.0
## Slowdown with nothing held.
@export_range(0.0, 40.0, 0.5, "suffix:m/s²") var coasting: float = 7.0

@export_group("Steering")
## Tightest turn at low speed.
@export_range(2.0, 30.0, 0.5, "suffix:m") var min_radius: float = 6.5
## Fastest turning at medium speed, and what is left of it at top speed.
@export_range(0.5, 6.0, 0.05, "suffix:rad/s") var turn_speed: float = 2.1
@export_range(0.2, 6.0, 0.05, "suffix:rad/s") var turn_speed_fast: float = 1.35
## How quickly the wheels turn, and how quickly they straighten.
@export_range(1.0, 30.0, 0.5) var steer_speed: float = 7.0
@export_range(1.0, 30.0, 0.5) var steer_return: float = 11.0
## How quickly sideways speed is pulled out by the tires, per second.
@export_range(0.5, 30.0, 0.1) var grip: float = 8.5

@export_group("Drift")
## Speed needed to start a drift.
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var drift_min_speed: float = 10.0
## Turning speed while drifting.
@export_range(0.5, 6.0, 0.05, "suffix:rad/s") var drift_turn: float = 2.55
## Grip while drifting. Lower slides further.
@export_range(0.1, 10.0, 0.1) var drift_grip: float = 1.9
## Speed lost per second while drifting.
@export_range(0.0, 40.0, 0.5, "suffix:m/s²") var drift_drag: float = 5.0
## Share of the speed lost to tire grip that comes back as forward speed.
@export_range(0.0, 1.0, 0.05) var corner_speed_kept: float = 0.7

@export_group("Boost")
## Top speed and extra push while the methane burns.
@export_range(1.0, 3.0, 0.05) var boost_speed: float = 1.45
@export_range(0.0, 80.0, 0.5, "suffix:m/s²") var boost_push: float = 26.0
## Seconds a full tank lasts.
@export_range(0.5, 20.0, 0.1, "suffix:s") var boost_seconds: float = 2.6

@export_group("Air")
## Downward pull while airborne.
@export_range(1.0, 100.0, 0.5, "suffix:m/s²") var gravity: float = 26.0
## Extra kick upwards when leaving a ramp. 1 is none.
@export_range(1.0, 3.0, 0.05) var ramp_kick: float = 1.35


## Fastest turning allowed at a speed.
func turn_limit(speed: float) -> float:
	var share: float = clampf(speed / top_speed, 0.0, 1.0)
	return minf(speed / min_radius, lerpf(turn_speed, turn_speed_fast, share * share))
