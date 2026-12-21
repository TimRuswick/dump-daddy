class_name PopIn
extends JuiceNode
## Pops the target in from small, past full size, then settles. Never blocks input.

## Plays by itself every time the target becomes visible.
@export var play_on_show: bool = true
## Seconds from start to settled.
@export_range(0.02, 1.0, 0.01, "suffix:s") var duration: float = 0.18
## Size it starts from, as a share of full size.
@export_range(0.0, 1.0, 0.01) var start_scale: float = 0.6
## Wait before starting, used to cascade a group. Only the visuals wait, never the input.
@export_range(0.0, 1.0, 0.01, "suffix:s") var stagger: float = 0.0
## Growth over time: 0 is start_scale, 1 is full size, above 1 overshoots. Empty uses a snappy default.
@export var curve: Curve


func _ready() -> void:
	super()
	if play_on_show and target.has_signal(&"visibility_changed"):
		target.connect(&"visibility_changed", _on_visibility_changed)
		_on_visibility_changed()


func play() -> void:
	var tween: Tween = _scale_tween()
	_step(0.0)
	if stagger > 0.0:
		tween.tween_interval(stagger)
	tween.tween_method(_step, 0.0, 1.0, duration)


func _step(t: float) -> void:
	var grown: float = curve.sample_baked(t) if curve != null \
			else float(Tween.interpolate_value(0.0, 1.0, t, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT))
	var from: float = lerpf(1.0, start_scale, minf(_strength(), 1.0))
	_apply_scale(Vector2.ONE * lerpf(from, 1.0, grown))


func _on_visibility_changed() -> void:
	if bool(target.call(&"is_visible_in_tree")):
		play()
