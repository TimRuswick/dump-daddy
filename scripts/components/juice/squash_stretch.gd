class_name SquashStretch
extends JuiceNode
## Squashes the target flat and wide, then springs back. For landings, impacts and presses.

## How far it squashes: 0.3 is 30% shorter and 30% wider.
@export_range(0.0, 0.9, 0.01) var amount: float = 0.25
## Seconds until it is back to rest.
@export_range(0.02, 1.0, 0.01, "suffix:s") var duration: float = 0.25
## Squash over time: 1 is fully squashed, 0 is rest, below 0 stretches tall. Empty uses a default.
@export var curve: Curve

var _power: float = 1.0


func play(power: float = 1.0) -> void:
	_power = power
	var tween: Tween = _scale_tween()
	_step(0.0)
	tween.tween_method(_step, 0.0, 1.0, duration)


func _step(t: float) -> void:
	var squash: float = curve.sample_baked(t) if curve != null else pow(1.0 - t, 2.0) * cos(t * TAU)
	squash *= minf(amount * _power * _strength(), 0.9)
	_apply_scale(Vector2(1.0 + squash, 1.0 - squash))
