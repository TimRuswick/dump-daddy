class_name Punch
extends JuiceNode
## Kicks the target's scale up and lets it spring back. For numbers, icons and pickups.

## How much bigger it gets at the peak, as a share of its size.
@export_range(0.0, 2.0, 0.01) var amount: float = 0.25
## Seconds until it is back to rest.
@export_range(0.02, 1.0, 0.01, "suffix:s") var duration: float = 0.22
## Size over time: 1 is the full kick, 0 is rest. Empty uses a fast springy default.
@export var curve: Curve

var _power: float = 1.0


## power scales this one punch: 1 is normal, 2 is twice as big.
func play(power: float = 1.0) -> void:
	_power = power
	var tween: Tween = _scale_tween()
	_step(0.0)
	tween.tween_method(_step, 0.0, 1.0, duration)


func _step(t: float) -> void:
	var kick: float = curve.sample_baked(t) if curve != null else pow(1.0 - t, 2.0) * cos(t * TAU)
	_apply_scale(Vector2.ONE * (1.0 + amount * _power * _strength() * kick))
